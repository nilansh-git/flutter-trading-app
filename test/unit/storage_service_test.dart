import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/constants/app_constants.dart';
import 'package:trading_app/core/services/storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('StorageService validation & corruption recovery', () {
    test('recovers cleanly from malformed JSON strings and records warnings',
        () async {
      SharedPreferences.setMockInitialValues({
        AppConstants.watchlistsKey: '{corrupt-json',
        AppConstants.walletBalanceKey: 'not-a-json-object',
        AppConstants.holdingsKey: '12345',
        AppConstants.orderHistoryKey: '{"bad": true}',
      });

      final storage = StorageService();
      await storage.init();

      expect(storage.loadWatchlistsSync(), isEmpty);
      expect(storage.loadWalletSync(), isNull);
      expect(storage.loadHoldingsSync(), isEmpty);
      expect(storage.loadOrderHistorySync(), isEmpty);
      expect(storage.hasRecoveryWarnings, isTrue);
      expect(storage.recoveryWarnings.length, 4);

      storage.clearRecoveryWarnings();
      expect(storage.hasRecoveryWarnings, isFalse);
    });

    test('rejects negative wallet balances and sanitizes invalid items',
        () async {
      SharedPreferences.setMockInitialValues({
        AppConstants.walletBalanceKey: jsonEncode({
          'balancePaise': -500,
          'initialBalancePaise': 10000000,
        }),
        AppConstants.watchlistsKey: jsonEncode([
          {
            'id': 'w1',
            'name': '  Tech\nList  ',
            'stockSymbols': ['TCS', 'INVALID_SYM', 'TCS', 'INFY'],
            'createdAt': DateTime.now().toIso8601String(),
            'updatedAt': DateTime.now().toIso8601String(),
          },
          {
            'id': 'w1', // duplicate ID dropped
            'name': 'Dup',
            'stockSymbols': ['ITC'],
            'createdAt': DateTime.now().toIso8601String(),
            'updatedAt': DateTime.now().toIso8601String(),
          },
          {
            'id': 'w2',
            'name': '   ', // blank name dropped
            'stockSymbols': ['ITC'],
            'createdAt': DateTime.now().toIso8601String(),
            'updatedAt': DateTime.now().toIso8601String(),
          },
        ]),
        AppConstants.holdingsKey: jsonEncode([
          {
            'symbol': 'FAKE',
            'quantity': 10,
            'totalInvestedPaise': 10000,
            'lastPrice': 10.0,
          },
          {
            'symbol': 'ITC',
            'quantity': -2,
            'totalInvestedPaise': 10000,
            'lastPrice': 445.0,
          },
          {
            'symbol': 'SBIN',
            'quantity': 5,
            'totalInvestedPaise': 310000,
            'lastPrice': 620.0,
          },
        ]),
      });

      final storage = StorageService();
      await storage.init();

      expect(storage.loadWalletSync(), isNull);

      final watchlists = storage.loadWatchlistsSync();
      expect(watchlists.length, 1);
      expect(watchlists.first.name, 'Tech List');
      expect(watchlists.first.stockSymbols, ['TCS', 'INFY']);

      final holdings = storage.loadHoldingsSync();
      expect(holdings.length, 1);
      expect(holdings.first.symbol, 'SBIN');
      expect(storage.hasRecoveryWarnings, isTrue);
    });

    test('persists realized P&L and theme mode preferences', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService();
      await storage.init();

      expect(storage.loadRealizedPnlPaiseSync(), 0);
      expect(storage.loadThemeModeSync(), 'dark');

      await storage.saveRealizedPnlPaise(15250);
      await storage.saveThemeMode('light');

      expect(storage.loadRealizedPnlPaiseSync(), 15250);
      expect(storage.loadThemeModeSync(), 'light');

      // Unknown theme falls back to dark
      await storage.prefs.setString(AppConstants.themeModeKey, 'unknown');
      expect(storage.loadThemeModeSync(), 'dark');
    });
  });
}
