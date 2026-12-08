import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/app_constants.dart';
import '../models/holding.dart';
import '../models/order.dart';
import '../models/stock.dart';
import '../models/wallet.dart';
import '../models/watchlist.dart';
import '../services/market_data_feed.dart';
import '../services/storage_service.dart';
import '../utils/money_utils.dart';

// ========== Core Services ==========

/// Market data feed provider - single source of price truth.
final marketDataFeedProvider = Provider<MarketDataFeed>((ref) {
  final feed = MarketDataFeed();
  if (!feed.isInitialized) {
    feed.initialize();
  }
  ref.onDispose(feed.dispose);
  return feed;
});

/// Storage service provider.
final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService();
});

// ========== Market Data State ==========

/// Notifier holding the latest snapshot of all stocks from [MarketDataFeed].
class PricesNotifier extends StateNotifier<Map<String, Stock>> {
  final MarketDataFeed _feed;
  StreamSubscription<Map<String, Stock>>? _subscription;

  PricesNotifier(this._feed) : super(_feed.currentPrices) {
    if (!_feed.isInitialized) {
      _feed.initialize();
      state = _feed.currentPrices;
    }
    _subscription = _feed.priceStream.listen((updates) {
      if (!mounted) return;
      state = {
        ...state,
        ...updates,
      };
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

final currentPricesProvider =
    StateNotifierProvider<PricesNotifier, Map<String, Stock>>((ref) {
  final feed = ref.watch(marketDataFeedProvider);
  return PricesNotifier(feed);
});

/// Fine-grained per-symbol provider: rebuilds listeners ONLY when this symbol's [Stock] changes.
final stockPriceProvider = Provider.family<Stock?, String>((ref, symbol) {
  return ref.watch(currentPricesProvider.select((prices) => prices[symbol]));
});

// ========== Watchlist State ==========

class WatchlistsNotifier extends StateNotifier<List<Watchlist>> {
  final StorageService _storage;

  WatchlistsNotifier(this._storage) : super(_loadInitial(_storage)) {
    if (_storage.loadWatchlistsSync().isEmpty) {
      _saveWatchlists();
    }
  }

  static List<Watchlist> _loadInitial(StorageService storage) {
    final watchlists = storage.loadWatchlistsSync();
    if (watchlists.isEmpty) {
      return [Watchlist(name: 'My Watchlist')];
    }
    return watchlists;
  }

  Future<void> _saveWatchlists() async {
    await _storage.saveWatchlists(state);
  }

  Future<Watchlist> createWatchlist(String name) async {
    final watchlist = Watchlist(name: name);
    state = [...state, watchlist];
    await _saveWatchlists();
    return watchlist;
  }

  Future<void> renameWatchlist(String id, String newName) async {
    state =
        state.map((w) => w.id == id ? w.copyWith(name: newName) : w).toList();
    await _saveWatchlists();
  }

  Future<void> deleteWatchlist(String id) async {
    state = state.where((w) => w.id != id).toList();
    await _saveWatchlists();
  }

  Future<void> addStockToWatchlist(String watchlistId, String symbol) async {
    state = state
        .map((w) => w.id == watchlistId ? w.addStock(symbol) : w)
        .toList();
    await _saveWatchlists();
  }

  Future<void> removeStockFromWatchlist(
      String watchlistId, String symbol) async {
    state = state
        .map((w) => w.id == watchlistId ? w.removeStock(symbol) : w)
        .toList();
    await _saveWatchlists();
  }

  Future<void> reorderStocks(
      String watchlistId, int oldIndex, int newIndex,
      {bool adjusted = false}) async {
    state = state
        .map((w) => w.id == watchlistId
            ? w.reorderStocks(oldIndex, newIndex, adjusted: adjusted)
            : w)
        .toList();
    await _saveWatchlists();
  }
}

final watchlistsProvider =
    StateNotifierProvider<WatchlistsNotifier, List<Watchlist>>((ref) {
  final storage = ref.watch(storageServiceProvider);
  return WatchlistsNotifier(storage);
});

// ========== Wallet State ==========

class WalletNotifier extends StateNotifier<Wallet> {
  final StorageService _storage;

  WalletNotifier(this._storage)
      : super(_storage.loadWalletSync() ??
            Wallet(
              balance: AppConstants.initialWalletBalance,
              initialBalance: AppConstants.initialWalletBalance,
            ));

  Future<void> _saveWallet() async {
    await _storage.saveWallet(state);
  }

  /// Deducts amount from wallet (buy order).
  Future<bool> deduct(double amount) async {
    if (!state.hasSufficientBalance(amount)) return false;
    state = state.deduct(amount);
    await _saveWallet();
    return true;
  }

  /// Adds amount to wallet (sell order).
  Future<void> add(double amount) async {
    state = state.add(amount);
    await _saveWallet();
  }

  /// Resets wallet to initial balance.
  Future<void> reset() async {
    state = Wallet(
      balance: AppConstants.initialWalletBalance,
      initialBalance: AppConstants.initialWalletBalance,
    );
    await _saveWallet();
  }
}

final walletProvider = StateNotifierProvider<WalletNotifier, Wallet>((ref) {
  final storage = ref.watch(storageServiceProvider);
  return WalletNotifier(storage);
});

// ========== Order History State ==========

class OrderHistoryNotifier extends StateNotifier<List<Order>> {
  final StorageService _storage;

  OrderHistoryNotifier(this._storage) : super(_storage.loadOrderHistorySync());

  Future<void> _saveOrders() async {
    await _storage.saveOrderHistory(state);
  }

  Future<void> addOrder(Order order) async {
    state = [order, ...state];
    await _saveOrders();
  }

  Future<void> clear() async {
    state = const [];
    await _saveOrders();
  }
}

final orderHistoryProvider =
    StateNotifierProvider<OrderHistoryNotifier, List<Order>>((ref) {
  final storage = ref.watch(storageServiceProvider);
  return OrderHistoryNotifier(storage);
});

// ========== Holdings State ==========

enum HoldingsSortOption {
  pnlDesc('P&L (High to Low)'),
  symbolAsc('Symbol (A-Z)'),
  valueDesc('Current Value (High to Low)');

  final String label;
  const HoldingsSortOption(this.label);
}

class HoldingsNotifier extends StateNotifier<Map<String, Holding>> {
  final StorageService _storage;

  HoldingsNotifier(this._storage) : super(_loadInitial(_storage));

  static Map<String, Holding> _loadInitial(StorageService storage) {
    final holdings = storage.loadHoldingsSync();
    return {
      for (final h in holdings)
        if (!h.isEmpty) h.symbol: h,
    };
  }

  Future<void> _saveHoldings() async {
    await _storage.saveHoldings(state.values.toList());
  }

  /// Buys stock - creates or updates holding with exact cost basis.
  Future<void> buy(String symbol, int quantity, double price) async {
    final existing = state[symbol];
    final newHolding = existing != null
        ? existing.addQuantity(quantity, price).copyWith(lastPrice: price)
        : Holding.fromPurchase(
            symbol: symbol,
            quantity: quantity,
            buyPrice: price,
            lastPrice: price,
          );

    state = {...state, symbol: newHolding};
    await _saveHoldings();
  }

  /// Sells stock - reduces quantity or removes holding if zero.
  Future<void> sell(String symbol, int quantity) async {
    final existing = state[symbol];
    if (existing == null) return;

    final newHolding = existing.removeQuantity(quantity);
    if (newHolding.isEmpty) {
      final newState = {...state};
      newState.remove(symbol);
      state = newState;
    } else {
      state = {...state, symbol: newHolding};
    }
    await _saveHoldings();
  }

  Holding? getHolding(String symbol) => state[symbol];
}

final holdingsProvider =
    StateNotifierProvider<HoldingsNotifier, Map<String, Holding>>((ref) {
  final storage = ref.watch(storageServiceProvider);
  return HoldingsNotifier(storage);
});

/// Fine-grained per-symbol holding provider.
final holdingBySymbolProvider =
    Provider.family<Holding?, String>((ref, symbol) {
  return ref.watch(holdingsProvider.select((map) => map[symbol]));
});

/// Current sort option for holdings (defaults to P&L descending).
final holdingsSortProvider = StateProvider<HoldingsSortOption>((ref) {
  return HoldingsSortOption.pnlDesc;
});

/// Immutable value-equal list of sorted holding symbols so ListView only
/// reorders when the symbol order actually changes.
class SymbolOrder {
  final List<String> symbols;
  const SymbolOrder(this.symbols);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SymbolOrder && listEquals(symbols, other.symbols);

  @override
  int get hashCode => Object.hashAll(symbols);
}

final sortedHoldingSymbolsProvider = Provider<SymbolOrder>((ref) {
  final holdings = ref.watch(holdingsProvider);
  final sortBy = ref.watch(holdingsSortProvider);

  if (holdings.isEmpty) return const SymbolOrder([]);

  if (sortBy == HoldingsSortOption.symbolAsc) {
    final symbols = holdings.keys.toList()..sort();
    return SymbolOrder(symbols);
  }

  final prices = ref.watch(currentPricesProvider);

  int liveCurrentValuePaise(Holding h) {
    final livePrice = prices[h.symbol]?.lastPrice ?? h.lastPrice;
    return MoneyUtils.toPaise(livePrice) * h.quantity;
  }

  int livePnlPaise(Holding h) {
    return liveCurrentValuePaise(h) - h.totalInvestedPaise;
  }

  final entries = holdings.values.toList();
  entries.sort((a, b) {
    switch (sortBy) {
      case HoldingsSortOption.pnlDesc:
        final cmp = livePnlPaise(b).compareTo(livePnlPaise(a));
        return cmp != 0 ? cmp : a.symbol.compareTo(b.symbol);
      case HoldingsSortOption.valueDesc:
        final cmp =
            liveCurrentValuePaise(b).compareTo(liveCurrentValuePaise(a));
        return cmp != 0 ? cmp : a.symbol.compareTo(b.symbol);
      case HoldingsSortOption.symbolAsc:
        return a.symbol.compareTo(b.symbol);
    }
  });

  return SymbolOrder(entries.map((e) => e.symbol).toList());
});

/// Live aggregate summary matching the exact sum of individual holding rows.
class HoldingsSummary {
  final int totalInvestedPaise;
  final int totalCurrentValuePaise;

  const HoldingsSummary({
    required this.totalInvestedPaise,
    required this.totalCurrentValuePaise,
  });

  double get totalInvested => MoneyUtils.fromPaise(totalInvestedPaise);
  double get totalCurrentValue => MoneyUtils.fromPaise(totalCurrentValuePaise);
  int get totalPnlPaise => totalCurrentValuePaise - totalInvestedPaise;
  double get totalPnl => MoneyUtils.fromPaise(totalPnlPaise);
  double get totalPnlPercent => totalInvestedPaise != 0
      ? (totalPnlPaise / totalInvestedPaise) * 100
      : 0.0;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HoldingsSummary &&
          totalInvestedPaise == other.totalInvestedPaise &&
          totalCurrentValuePaise == other.totalCurrentValuePaise;

  @override
  int get hashCode => Object.hash(totalInvestedPaise, totalCurrentValuePaise);
}

final holdingsSummaryProvider = Provider<HoldingsSummary>((ref) {
  final holdings = ref.watch(holdingsProvider);
  final prices = ref.watch(currentPricesProvider);

  var investedPaise = 0;
  var currentPaise = 0;

  for (final h in holdings.values) {
    investedPaise += h.totalInvestedPaise;
    final livePrice = prices[h.symbol]?.lastPrice ?? h.lastPrice;
    currentPaise += MoneyUtils.toPaise(livePrice) * h.quantity;
  }

  return HoldingsSummary(
    totalInvestedPaise: investedPaise,
    totalCurrentValuePaise: currentPaise,
  );
});

// ========== Tick Interval Setting ==========

final tickIntervalProvider = StateProvider<int>((ref) {
  return AppConstants.defaultTickIntervalMs;
});
