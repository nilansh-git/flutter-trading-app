import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';
import '../models/holding.dart';
import '../models/order.dart';
import '../models/wallet.dart';
import '../models/watchlist.dart';
import '../utils/input_sanitizer.dart';
import '../utils/money_utils.dart';

/// Service for persisting app data using SharedPreferences with schema
/// validation and corruption recovery.
class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  SharedPreferences? _prefs;
  final List<String> _recoveryWarnings = [];

  /// Non-fatal warnings recorded when corrupted/invalid persisted data was repaired.
  List<String> get recoveryWarnings => List.unmodifiable(_recoveryWarnings);
  bool get hasRecoveryWarnings => _recoveryWarnings.isNotEmpty;

  void clearRecoveryWarnings() => _recoveryWarnings.clear();

  /// Initializes the storage service.
  Future<void> init() async {
    _recoveryWarnings.clear();
    _prefs = await SharedPreferences.getInstance();
  }

  SharedPreferences get prefs {
    if (_prefs == null) {
      throw StateError('StorageService not initialized. Call init() first.');
    }
    return _prefs!;
  }

  void _recordWarning(String message) {
    if (!_recoveryWarnings.contains(message)) {
      _recoveryWarnings.add(message);
    }
  }

  // ========== Watchlists ==========

  Future<void> saveWatchlists(List<Watchlist> watchlists) async {
    final jsonList = watchlists.map((w) => w.toJson()).toList();
    await prefs.setString(AppConstants.watchlistsKey, jsonEncode(jsonList));
  }

  List<Watchlist> loadWatchlistsSync() {
    final jsonString = _prefs?.getString(AppConstants.watchlistsKey);
    if (jsonString == null || jsonString.isEmpty) return [];

    try {
      final decoded = jsonDecode(jsonString);
      if (decoded is! List) {
        _recordWarning('Recovered watchlists from corrupted storage format.');
        return [];
      }

      final seenIds = <String>{};
      final result = <Watchlist>[];
      var repaired = false;

      for (final item in decoded) {
        if (item is! Map<String, dynamic>) {
          repaired = true;
          continue;
        }
        try {
          final raw = Watchlist.fromJson(item);
          final cleanName = InputSanitizer.sanitizeWatchlistName(raw.name);
          if (cleanName.isEmpty || seenIds.contains(raw.id)) {
            repaired = true;
            continue;
          }
          seenIds.add(raw.id);

          final validSymbols = <String>[];
          final seenSymbols = <String>{};
          for (final sym in raw.stockSymbols) {
            if (AppConstants.validSymbolSet.contains(sym) &&
                seenSymbols.add(sym)) {
              validSymbols.add(sym);
            } else {
              repaired = true;
            }
          }

          if (cleanName != raw.name) repaired = true;
          result.add(raw.copyWith(name: cleanName, stockSymbols: validSymbols));
        } catch (_) {
          repaired = true;
        }
      }

      if (repaired) {
        _recordWarning('Some invalid watchlist entries were cleaned up.');
      }
      return result;
    } catch (_) {
      _recordWarning('Recovered watchlists after storage corruption.');
      return [];
    }
  }

  Future<List<Watchlist>> loadWatchlists() async => loadWatchlistsSync();

  // ========== Wallet ==========

  Future<void> saveWallet(Wallet wallet) async {
    await prefs.setString(
        AppConstants.walletBalanceKey, jsonEncode(wallet.toJson()));
  }

  Wallet? loadWalletSync() {
    final jsonString = _prefs?.getString(AppConstants.walletBalanceKey);
    if (jsonString == null || jsonString.isEmpty) return null;

    try {
      final decoded = jsonDecode(jsonString);
      if (decoded is! Map<String, dynamic>) {
        _recordWarning('Reset wallet balance due to corrupted storage.');
        return null;
      }
      final wallet = Wallet.fromJson(decoded);
      if (wallet.balancePaise < 0 || wallet.initialBalancePaise <= 0) {
        _recordWarning('Reset invalid negative wallet balance.');
        return null;
      }
      return wallet;
    } catch (_) {
      _recordWarning('Reset wallet balance after storage corruption.');
      return null;
    }
  }

  Future<Wallet?> loadWallet() async => loadWalletSync();

  // ========== Order History ==========

  Future<void> saveOrderHistory(List<Order> orders) async {
    final jsonList = orders.map((o) => o.toJson()).toList();
    await prefs.setString(AppConstants.orderHistoryKey, jsonEncode(jsonList));
  }

  List<Order> loadOrderHistorySync() {
    final jsonString = _prefs?.getString(AppConstants.orderHistoryKey);
    if (jsonString == null || jsonString.isEmpty) return [];

    try {
      final decoded = jsonDecode(jsonString);
      if (decoded is! List) {
        _recordWarning('Recovered order history from corrupted storage.');
        return [];
      }

      final result = <Order>[];
      var repaired = false;

      for (final item in decoded) {
        if (item is! Map<String, dynamic>) {
          repaired = true;
          continue;
        }
        try {
          final order = Order.fromJson(item);
          if (!AppConstants.validSymbolSet.contains(order.symbol) ||
              order.quantity <= 0 ||
              order.quantity > AppConstants.maxOrderQuantity ||
              !order.price.isFinite ||
              order.price <= 0 ||
              !order.value.isFinite ||
              order.value <= 0) {
            repaired = true;
            continue;
          }
          final expectedPaise =
              MoneyUtils.toPaise(order.price) * order.quantity;
          if (MoneyUtils.toPaise(order.value) != expectedPaise) {
            repaired = true;
            continue;
          }
          result.add(order);
        } catch (_) {
          repaired = true;
        }
      }

      if (repaired) {
        _recordWarning('Skipped invalid records in saved order history.');
      }
      return result;
    } catch (_) {
      _recordWarning('Recovered order history after storage corruption.');
      return [];
    }
  }

  Future<List<Order>> loadOrderHistory() async => loadOrderHistorySync();

  // ========== Holdings ==========

  Future<void> saveHoldings(List<Holding> holdings) async {
    final jsonList = holdings.map((h) => h.toJson()).toList();
    await prefs.setString(AppConstants.holdingsKey, jsonEncode(jsonList));
  }

  List<Holding> loadHoldingsSync() {
    final jsonString = _prefs?.getString(AppConstants.holdingsKey);
    if (jsonString == null || jsonString.isEmpty) return [];

    try {
      final decoded = jsonDecode(jsonString);
      if (decoded is! List) {
        _recordWarning('Recovered holdings from corrupted storage.');
        return [];
      }

      final seenSymbols = <String>{};
      final result = <Holding>[];
      var repaired = false;

      for (final item in decoded) {
        if (item is! Map<String, dynamic>) {
          repaired = true;
          continue;
        }
        try {
          final holding = Holding.fromJson(item);
          if (!AppConstants.validSymbolSet.contains(holding.symbol) ||
              !seenSymbols.add(holding.symbol) ||
              holding.quantity <= 0 ||
              holding.quantity > AppConstants.maxOrderQuantity ||
              holding.totalInvestedPaise <= 0 ||
              holding.lastPrice <= 0) {
            repaired = true;
            continue;
          }
          result.add(holding);
        } catch (_) {
          repaired = true;
        }
      }

      if (repaired) {
        _recordWarning('Cleaned invalid entries in saved holdings.');
      }
      return result;
    } catch (_) {
      _recordWarning('Recovered holdings after storage corruption.');
      return [];
    }
  }

  Future<List<Holding>> loadHoldings() async => loadHoldingsSync();

  // ========== Realized P&L & Theme Mode ==========

  Future<void> saveRealizedPnlPaise(int paise) async {
    await prefs.setInt(AppConstants.realizedPnlKey, paise);
  }

  int loadRealizedPnlPaiseSync() {
    return _prefs?.getInt(AppConstants.realizedPnlKey) ?? 0;
  }

  Future<void> saveThemeMode(String mode) async {
    await prefs.setString(AppConstants.themeModeKey, mode);
  }

  String loadThemeModeSync() {
    final value = _prefs?.getString(AppConstants.themeModeKey);
    if (value == 'light' || value == 'dark' || value == 'system') {
      return value!;
    }
    return 'dark';
  }

  Future<void> clearAll() async {
    _recoveryWarnings.clear();
    await prefs.clear();
  }
}
