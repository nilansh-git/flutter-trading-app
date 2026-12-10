import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/app_constants.dart';
import '../models/holding.dart';
import '../models/order.dart';
import '../models/stock.dart';
import '../models/wallet.dart';
import '../models/watchlist.dart';
import '../services/market_data_feed.dart';
import '../services/storage_service.dart';
import '../utils/async_mutex.dart';
import '../utils/input_sanitizer.dart';
import '../utils/money_utils.dart';

// ========== Core Services ==========

/// Market data feed provider - single source of price truth.
final marketDataFeedProvider = Provider<MarketDataFeed>((ref) {
  final feed = MarketDataFeed();
  if (!feed.isInitialized) {
    feed.initialize();
  }
  ref.onDispose(feed.pause);
  return feed;
});

/// Storage service provider.
final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService();
});

/// Mutex serializing order execution to prevent double-tap races.
final orderExecutionMutexProvider = Provider<AsyncMutex>((ref) {
  return AsyncMutex();
});

// ========== Market Data State ==========

/// Notifier holding the latest snapshot of all stocks from [MarketDataFeed].
/// Coalesces rapid stress-mode timer ticks (~60fps) while applying normal
/// and manual ticks immediately.
class PricesNotifier extends StateNotifier<Map<String, Stock>> {
  final MarketDataFeed _feed;
  StreamSubscription<Map<String, Stock>>? _subscription;
  final Map<String, Stock> _pendingUpdates = {};
  Timer? _coalesceTimer;

  PricesNotifier(this._feed) : super(_feed.currentPrices) {
    if (!_feed.isInitialized) {
      _feed.initialize();
      state = _feed.currentPrices;
    }
    _subscription = _feed.priceStream.listen((updates) {
      if (!mounted) return;
      if (_feed.isRunning &&
          _feed.tickIntervalMs <= AppConstants.coalesceThresholdMs) {
        _pendingUpdates.addAll(updates);
        _coalesceTimer ??= Timer(
          const Duration(milliseconds: AppConstants.coalesceIntervalMs),
          _flushPending,
        );
      } else {
        if (_pendingUpdates.isNotEmpty) {
          _pendingUpdates.addAll(updates);
          _flushPending();
        } else {
          state = {
            ...state,
            ...updates,
          };
        }
      }
    });
  }

  void _flushPending() {
    _coalesceTimer?.cancel();
    _coalesceTimer = null;
    if (!mounted || _pendingUpdates.isEmpty) return;
    final batch = Map<String, Stock>.from(_pendingUpdates);
    _pendingUpdates.clear();
    state = {
      ...state,
      ...batch,
    };
  }

  @override
  void dispose() {
    _coalesceTimer?.cancel();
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

/// Rolling price history points for a symbol, updated on each tick.
final stockHistoryProvider =
    Provider.family<List<double>, String>((ref, symbol) {
  ref.watch(stockPriceProvider(symbol));
  return ref.read(marketDataFeedProvider).getPriceHistory(symbol);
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
    final cleanName = InputSanitizer.sanitizeWatchlistName(name);
    if (cleanName.isEmpty) {
      throw ArgumentError('Watchlist name cannot be empty');
    }
    final duplicate = state.any(
        (w) => w.name.trim().toLowerCase() == cleanName.toLowerCase());
    if (duplicate) {
      throw ArgumentError('A watchlist named "$cleanName" already exists');
    }
    final watchlist = Watchlist(name: cleanName);
    state = [...state, watchlist];
    await _saveWatchlists();
    return watchlist;
  }

  Future<void> renameWatchlist(String id, String newName) async {
    final cleanName = InputSanitizer.sanitizeWatchlistName(newName);
    if (cleanName.isEmpty) {
      throw ArgumentError('Watchlist name cannot be empty');
    }
    final duplicate = state.any(
        (w) => w.id != id && w.name.trim().toLowerCase() == cleanName.toLowerCase());
    if (duplicate) {
      throw ArgumentError('A watchlist named "$cleanName" already exists');
    }
    state = state
        .map((w) => w.id == id ? w.copyWith(name: cleanName) : w)
        .toList();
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

  /// Inserts a stock at [index] (used by swipe-to-remove Undo).
  Future<void> insertStockAt(
      String watchlistId, String symbol, int index) async {
    state = state.map((w) {
      if (w.id != watchlistId || w.stockSymbols.contains(symbol)) return w;
      final list = List<String>.from(w.stockSymbols);
      final clampedIndex = index.clamp(0, list.length);
      list.insert(clampedIndex, symbol);
      return w.copyWith(stockSymbols: list);
    }).toList();
    await _saveWatchlists();
  }

  /// Reorders the watchlists list itself and persists order.
  Future<void> reorderWatchlists(int oldIndex, int newIndex,
      {bool adjusted = false}) async {
    if (oldIndex < 0 || oldIndex >= state.length) return;
    final maxNew = adjusted ? state.length - 1 : state.length;
    if (newIndex < 0 || newIndex > maxNew) return;

    var targetIndex = newIndex;
    if (!adjusted && oldIndex < targetIndex) {
      targetIndex -= 1;
    }
    if (targetIndex == oldIndex) return;

    final list = List<Watchlist>.from(state);
    final moved = list.removeAt(oldIndex);
    list.insert(targetIndex, moved);
    state = list;
    await _saveWatchlists();
  }

  /// Duplicates an existing watchlist with a unique sanitized name.
  Future<Watchlist?> duplicateWatchlist(String id) async {
    final source = state.where((w) => w.id == id).firstOrNull;
    if (source == null) return null;

    var candidate = InputSanitizer.sanitizeWatchlistName('${source.name} Copy');
    var suffix = 2;
    while (state.any(
        (w) => w.name.trim().toLowerCase() == candidate.toLowerCase())) {
      candidate =
          InputSanitizer.sanitizeWatchlistName('${source.name} $suffix');
      suffix++;
    }

    final copy = Watchlist(
      name: candidate,
      stockSymbols: List<String>.from(source.stockSymbols),
    );
    state = [...state, copy];
    await _saveWatchlists();
    return copy;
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
    if (!amount.isFinite || amount <= 0) return false;
    if (!state.hasSufficientBalance(amount)) return false;
    state = state.deduct(amount);
    await _saveWallet();
    return true;
  }

  /// Adds amount to wallet (sell order).
  Future<void> add(double amount) async {
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError.value(amount, 'amount', 'Credit must be positive');
    }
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
  /// Returns the exact cost basis (in paise) of the sold shares.
  Future<int> sell(String symbol, int quantity) async {
    if (quantity <= 0) {
      throw ArgumentError.value(quantity, 'quantity', 'Sell qty must be > 0');
    }
    final existing = state[symbol];
    if (existing == null || quantity > existing.quantity) {
      throw StateError('Insufficient holding quantity for $symbol');
    }

    final newHolding = existing.removeQuantity(quantity);
    final soldCostBasisPaise =
        existing.totalInvestedPaise - newHolding.totalInvestedPaise;
    if (newHolding.isEmpty) {
      final newState = {...state};
      newState.remove(symbol);
      state = newState;
    } else {
      state = {...state, symbol: newHolding};
    }
    await _saveHoldings();
    return soldCostBasisPaise;
  }

  Future<void> clear() async {
    state = const {};
    await _saveHoldings();
  }

  Holding? getHolding(String symbol) => state[symbol];
}

// ========== Realized P&L & Trade Executor ==========

class RealizedPnlNotifier extends StateNotifier<int> {
  final StorageService _storage;

  RealizedPnlNotifier(this._storage)
      : super(_storage.loadRealizedPnlPaiseSync());

  Future<void> addPaise(int deltaPaise) async {
    state = state + deltaPaise;
    await _storage.saveRealizedPnlPaise(state);
  }

  Future<void> reset() async {
    state = 0;
    await _storage.saveRealizedPnlPaise(0);
  }
}

final realizedPnlPaiseProvider =
    StateNotifierProvider<RealizedPnlNotifier, int>((ref) {
  final storage = ref.watch(storageServiceProvider);
  return RealizedPnlNotifier(storage);
});

class TradeExecutionException implements Exception {
  final String message;
  const TradeExecutionException(this.message);
  @override
  String toString() => message;
}

class TradeExecutor {
  final Ref _ref;
  TradeExecutor(this._ref);

  /// Executes a market order atomically at the latest feed LTP, updating
  /// wallet, holdings, realized P&L, and order history.
  Future<Order> submitOrder({
    required String symbol,
    required OrderSide side,
    required int quantity,
  }) async {
    if (quantity <= 0 || quantity > AppConstants.maxOrderQuantity) {
      throw const TradeExecutionException(
          'Quantity must be between 1 and ${AppConstants.maxOrderQuantity}');
    }

    return _ref.read(orderExecutionMutexProvider).synchronized(() async {
      final stock = _ref.read(marketDataFeedProvider).getPrice(symbol) ??
          _ref.read(stockPriceProvider(symbol));
      if (stock == null) {
        throw TradeExecutionException('$symbol not found in market data');
      }

      final price = stock.lastPrice;
      final value = MoneyUtils.multiply(price, quantity);

      if (side == OrderSide.buy) {
        final wallet = _ref.read(walletProvider);
        if (!wallet.hasSufficientBalance(value)) {
          throw TradeExecutionException(
              'Insufficient balance at live quote ₹${price.toStringAsFixed(2)}. Need ₹${value.toStringAsFixed(2)}, available ₹${wallet.balance.toStringAsFixed(2)}');
        }
        final ok = await _ref.read(walletProvider.notifier).deduct(value);
        if (!ok) {
          throw const TradeExecutionException('Insufficient wallet balance');
        }
        await _ref
            .read(holdingsProvider.notifier)
            .buy(symbol, quantity, price);
      } else {
        final holding = _ref.read(holdingBySymbolProvider(symbol));
        if (holding == null || holding.quantity <= 0) {
          throw TradeExecutionException(
              'You have no holdings in $symbol to sell');
        }
        if (quantity > holding.quantity) {
          throw TradeExecutionException(
              'You only hold ${holding.quantity} shares of $symbol');
        }
        final soldCostPaise =
            await _ref.read(holdingsProvider.notifier).sell(symbol, quantity);
        final proceedsPaise = MoneyUtils.toPaise(value);
        await _ref.read(walletProvider.notifier).add(value);
        await _ref
            .read(realizedPnlPaiseProvider.notifier)
            .addPaise(proceedsPaise - soldCostPaise);
      }

      final order = Order(
        symbol: symbol,
        side: side,
        quantity: quantity,
        price: price,
        value: value,
      );
      await _ref.read(orderHistoryProvider.notifier).addOrder(order);
      return order;
    });
  }

  /// Resets wallet, holdings, order history, and realized P&L to initial demo state.
  Future<void> resetDemoAccount() async {
    await _ref.read(orderExecutionMutexProvider).synchronized(() async {
      await _ref.read(walletProvider.notifier).reset();
      await _ref.read(holdingsProvider.notifier).clear();
      await _ref.read(orderHistoryProvider.notifier).clear();
      await _ref.read(realizedPnlPaiseProvider.notifier).reset();
    });
  }
}

final tradeExecutorProvider = Provider<TradeExecutor>((ref) {
  return TradeExecutor(ref);
});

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

  // Subscribe ONLY to live prices of currently held symbols so unrelated
  // stock ticks do not trigger portfolio re-sorting.
  final heldPrices = <String, double>{
    for (final h in holdings.values)
      h.symbol: ref.watch(stockPriceProvider(h.symbol))?.lastPrice ?? h.lastPrice,
  };

  int liveCurrentValuePaise(Holding h) {
    return MoneyUtils.toPaise(heldPrices[h.symbol]!) * h.quantity;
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
  final Map<String, int> currentValueBySymbolPaise;

  const HoldingsSummary({
    required this.totalInvestedPaise,
    required this.totalCurrentValuePaise,
    this.currentValueBySymbolPaise = const {},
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
          totalCurrentValuePaise == other.totalCurrentValuePaise &&
          mapEquals(currentValueBySymbolPaise, other.currentValueBySymbolPaise);

  @override
  int get hashCode => Object.hash(
        totalInvestedPaise,
        totalCurrentValuePaise,
        Object.hashAllUnordered(
          currentValueBySymbolPaise.entries.map((e) => Object.hash(e.key, e.value)),
        ),
      );
}

final holdingsSummaryProvider = Provider<HoldingsSummary>((ref) {
  final holdings = ref.watch(holdingsProvider);
  if (holdings.isEmpty) {
    return const HoldingsSummary(
      totalInvestedPaise: 0,
      totalCurrentValuePaise: 0,
    );
  }

  var investedPaise = 0;
  var currentPaise = 0;
  final valueBySymbol = <String, int>{};

  for (final h in holdings.values) {
    investedPaise += h.totalInvestedPaise;
    final livePrice =
        ref.watch(stockPriceProvider(h.symbol))?.lastPrice ?? h.lastPrice;
    final valPaise = MoneyUtils.toPaise(livePrice) * h.quantity;
    currentPaise += valPaise;
    valueBySymbol[h.symbol] = valPaise;
  }

  return HoldingsSummary(
    totalInvestedPaise: investedPaise,
    totalCurrentValuePaise: currentPaise,
    currentValueBySymbolPaise: Map.unmodifiable(valueBySymbol),
  );
});

/// Static invested capital across all holdings (changes only on Buy/Sell, never on ticks).
final totalInvestedPaiseProvider = Provider<int>((ref) {
  final holdings = ref.watch(holdingsProvider);
  return holdings.values.fold<int>(0, (sum, h) => sum + h.totalInvestedPaise);
});

// ========== Live Market Filter, Sort & Pulse ==========

enum MarketFilter {
  all('All'),
  gainers('Gainers'),
  losers('Losers');

  final String label;
  const MarketFilter(this.label);
}

enum MarketSort {
  symbolDefault('Default'),
  topGainers('Top Gainers'),
  topLosers('Top Losers'),
  alphabetical('Symbol (A-Z)'),
  priceDesc('Price (High-Low)');

  final String label;
  const MarketSort(this.label);
}

final marketFilterProvider = StateProvider<MarketFilter>((ref) {
  return MarketFilter.all;
});

final marketSortProvider = StateProvider<MarketSort>((ref) {
  return MarketSort.symbolDefault;
});

final marketSearchQueryProvider = StateProvider<String>((ref) => '');

class MarketPulse {
  final int advancers;
  final int decliners;
  final double avgChangePercent;

  const MarketPulse({
    required this.advancers,
    required this.decliners,
    required this.avgChangePercent,
  });

  int get total => advancers + decliners;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MarketPulse &&
          advancers == other.advancers &&
          decliners == other.decliners &&
          avgChangePercent == other.avgChangePercent;

  @override
  int get hashCode => Object.hash(advancers, decliners, avgChangePercent);
}

final marketPulseProvider = Provider<MarketPulse>((ref) {
  final prices = ref.watch(currentPricesProvider);
  if (prices.isEmpty) {
    return const MarketPulse(advancers: 0, decliners: 0, avgChangePercent: 0);
  }
  var adv = 0;
  var dec = 0;
  var sumPct = 0.0;
  for (final stock in prices.values) {
    if (stock.change >= 0) {
      adv++;
    } else {
      dec++;
    }
    sumPct += stock.changePercent;
  }
  return MarketPulse(
    advancers: adv,
    decliners: dec,
    avgChangePercent: sumPct / prices.length,
  );
});

final filteredMarketSymbolsProvider = Provider<SymbolOrder>((ref) {
  final filter = ref.watch(marketFilterProvider);
  final sort = ref.watch(marketSortProvider);
  final query = ref.watch(marketSearchQueryProvider).trim().toLowerCase();

  Iterable<String> base = AppConstants.stockSymbols;
  if (query.isNotEmpty) {
    base = base.where((s) {
      final name = (AppConstants.stockNames[s] ?? '').toLowerCase();
      final sector = (AppConstants.stockSectors[s] ?? '').toLowerCase();
      return s.toLowerCase().contains(query) ||
          name.contains(query) ||
          sector.contains(query);
    });
  }

  // Only watch prices when filtering/sorting by live market movement
  if (filter == MarketFilter.all &&
      (sort == MarketSort.symbolDefault || sort == MarketSort.alphabetical)) {
    final list = base.toList();
    if (sort == MarketSort.alphabetical) {
      list.sort();
    }
    return SymbolOrder(list);
  }

  final prices = ref.watch(currentPricesProvider);
  final symbols = base.where((s) {
    final stock = prices[s];
    if (stock == null) return filter == MarketFilter.all;
    switch (filter) {
      case MarketFilter.all:
        return true;
      case MarketFilter.gainers:
        return stock.change > 0;
      case MarketFilter.losers:
        return stock.change < 0;
    }
  }).toList();

  symbols.sort((a, b) {
    final sa = prices[a];
    final sb = prices[b];
    switch (sort) {
      case MarketSort.symbolDefault:
        return AppConstants.stockSymbols
            .indexOf(a)
            .compareTo(AppConstants.stockSymbols.indexOf(b));
      case MarketSort.alphabetical:
        return a.compareTo(b);
      case MarketSort.topGainers:
        return (sb?.changePercent ?? 0).compareTo(sa?.changePercent ?? 0);
      case MarketSort.topLosers:
        return (sa?.changePercent ?? 0).compareTo(sb?.changePercent ?? 0);
      case MarketSort.priceDesc:
        return (sb?.lastPrice ?? 0).compareTo(sa?.lastPrice ?? 0);
    }
  });

  return SymbolOrder(symbols);
});

// ========== Order History Filter & Search ==========

enum OrderFilter {
  all('All'),
  buy('Buy'),
  sell('Sell');

  final String label;
  const OrderFilter(this.label);
}

final orderFilterProvider = StateProvider<OrderFilter>((ref) {
  return OrderFilter.all;
});

final orderSearchQueryProvider = StateProvider<String>((ref) => '');

final filteredOrdersProvider = Provider<List<Order>>((ref) {
  final orders = ref.watch(orderHistoryProvider);
  final filter = ref.watch(orderFilterProvider);
  final query = ref.watch(orderSearchQueryProvider).trim().toLowerCase();

  return orders.where((o) {
    if (filter == OrderFilter.buy && o.side != OrderSide.buy) return false;
    if (filter == OrderFilter.sell && o.side != OrderSide.sell) return false;
    if (query.isNotEmpty) {
      final name = (AppConstants.stockNames[o.symbol] ?? '').toLowerCase();
      return o.symbol.toLowerCase().contains(query) ||
          name.contains(query) ||
          o.id.toLowerCase().contains(query);
    }
    return true;
  }).toList();
});

// ========== Tick Interval & Theme Settings ==========

final tickIntervalProvider = StateProvider<int>((ref) {
  return AppConstants.defaultTickIntervalMs;
});

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  final StorageService _storage;

  ThemeModeNotifier(this._storage)
      : super(_parseMode(_storage.loadThemeModeSync()));

  static ThemeMode _parseMode(String raw) {
    switch (raw) {
      case 'light':
        return ThemeMode.light;
      case 'system':
        return ThemeMode.system;
      case 'dark':
      default:
        return ThemeMode.dark;
    }
  }

  Future<void> toggle() async {
    final next = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    state = next;
    await _storage.saveThemeMode(next == ThemeMode.light ? 'light' : 'dark');
  }

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    final serialized = mode == ThemeMode.light
        ? 'light'
        : (mode == ThemeMode.system ? 'system' : 'dark');
    await _storage.saveThemeMode(serialized);
  }
}

final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  final storage = ref.watch(storageServiceProvider);
  return ThemeModeNotifier(storage);
});
