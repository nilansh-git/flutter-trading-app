import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';
import '../models/holding.dart';
import '../models/order.dart';
import '../models/wallet.dart';
import '../models/watchlist.dart';

/// Service for persisting app data using SharedPreferences.
class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  SharedPreferences? _prefs;

  /// Initializes the storage service.
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  SharedPreferences get prefs {
    if (_prefs == null) {
      throw StateError('StorageService not initialized. Call init() first.');
    }
    return _prefs!;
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
      final jsonList = jsonDecode(jsonString) as List;
      return jsonList
          .map((json) => Watchlist.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (_) {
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
      return Wallet.fromJson(jsonDecode(jsonString) as Map<String, dynamic>);
    } catch (_) {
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
      final jsonList = jsonDecode(jsonString) as List;
      return jsonList
          .map((json) => Order.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (_) {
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
      final jsonList = jsonDecode(jsonString) as List;
      return jsonList
          .map((json) => Holding.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<Holding>> loadHoldings() async => loadHoldingsSync();

  Future<void> clearAll() async {
    await prefs.clear();
  }
}
