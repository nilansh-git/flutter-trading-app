import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/constants/app_constants.dart';
import 'package:trading_app/core/models/holding.dart';
import 'package:trading_app/core/models/order.dart';
import 'package:trading_app/core/models/wallet.dart';
import 'package:trading_app/core/models/watchlist.dart';
import 'package:trading_app/core/providers/app_providers.dart';
import 'package:trading_app/core/services/market_data_feed.dart';
import 'package:trading_app/core/services/storage_service.dart';
import 'package:trading_app/core/utils/money_utils.dart';
import 'package:trading_app/features/buy_sell_ticket/views/buy_sell_ticket_screen.dart';
import 'package:trading_app/shared/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Security & Monetary Domain Invariants', () {
    test('MoneyUtils rejects NaN and infinite amounts', () {
      expect(() => MoneyUtils.toPaise(double.nan), throwsArgumentError);
      expect(() => MoneyUtils.toPaise(double.infinity), throwsArgumentError);
      expect(() => MoneyUtils.toPaise(double.negativeInfinity),
          throwsArgumentError);
      expect(MoneyUtils.round2(19.994), 19.99);
      expect(MoneyUtils.round2(19.995), 20.00);
    });

    test('Wallet blocks negative/zero deduct, negative/zero add, and overdrafts',
        () {
      final wallet = Wallet(balance: 1000.00, initialBalance: 1000.00);

      expect(() => Wallet(balance: -1, initialBalance: 1000), throwsArgumentError);
      expect(() => Wallet(balance: 1000, initialBalance: 0), throwsArgumentError);

      // Prevent free-money via negative deduct or steal-money via negative add
      expect(() => wallet.deduct(-100), throwsArgumentError);
      expect(() => wallet.deduct(0), throwsArgumentError);
      expect(() => wallet.add(-100), throwsArgumentError);
      expect(() => wallet.add(0), throwsArgumentError);
      expect(() => wallet.deduct(1000.01), throwsStateError);

      // Exact spend down to ₹0.00 succeeds cleanly
      final emptied = wallet.deduct(1000.00);
      expect(emptied.balancePaise, 0);
      expect(emptied.balance, 0.0);
    });

    test('Holding blocks negative/zero purchase, negative add, and oversell',
        () {
      expect(
        () => Holding.fromPurchase(symbol: 'ITC', quantity: 0, buyPrice: 445),
        throwsArgumentError,
      );
      expect(
        () => Holding.fromPurchase(symbol: 'ITC', quantity: 1, buyPrice: 0),
        throwsArgumentError,
      );

      final h = Holding.fromPurchase(symbol: 'ITC', quantity: 5, buyPrice: 445);
      expect(() => h.addQuantity(0, 445), throwsArgumentError);
      expect(() => h.addQuantity(-2, 445), throwsArgumentError);
      expect(() => h.removeQuantity(0), throwsRangeError);
      expect(() => h.removeQuantity(-1), throwsRangeError);
      expect(() => h.removeQuantity(6), throwsRangeError);
    });
  });

  group('Concurrency & Race-Condition Protection', () {
    late StorageService storage;
    late MarketDataFeed feed;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      storage = StorageService();
      await storage.init();
      feed = MarketDataFeed.isolated(random: Random(90));
      feed.initialize(startTicking: false);
    });

    tearDown(() => feed.dispose());

    test('concurrent double-tap Buy orders cannot overdraw wallet', () async {
      final container = ProviderContainer(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          marketDataFeedProvider.overrideWithValue(feed),
        ],
      );
      final executor = container.read(tradeExecutorProvider);

      // Each order = 30 * 2450 = 73,500 (>50% of 100,000 wallet).
      // Running concurrently must allow exactly 1 success and 1 failure.
      final results = await Future.wait([
        executor
            .submitOrder(symbol: 'RELIANCE', side: OrderSide.buy, quantity: 30)
            .then<Object>((o) => o)
            .catchError((Object e) => e),
        executor
            .submitOrder(symbol: 'RELIANCE', side: OrderSide.buy, quantity: 30)
            .then<Object>((o) => o)
            .catchError((Object e) => e),
      ]);

      final successes = results.whereType<Order>().toList();
      final failures = results.whereType<TradeExecutionException>().toList();

      expect(successes.length, 1);
      expect(failures.length, 1);
      expect(container.read(walletProvider).balance, 26500.00);
      expect(container.read(holdingBySymbolProvider('RELIANCE'))?.quantity, 30);
      expect(container.read(orderHistoryProvider).length, 1);

      container.dispose();
    });

    test('concurrent double-tap Sell orders cannot double-credit wallet',
        () async {
      final container = ProviderContainer(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          marketDataFeedProvider.overrideWithValue(feed),
        ],
      );
      final executor = container.read(tradeExecutorProvider);

      await executor.submitOrder(
          symbol: 'ITC', side: OrderSide.buy, quantity: 10);

      final results = await Future.wait([
        executor
            .submitOrder(symbol: 'ITC', side: OrderSide.sell, quantity: 10)
            .then<Object>((o) => o)
            .catchError((Object e) => e),
        executor
            .submitOrder(symbol: 'ITC', side: OrderSide.sell, quantity: 10)
            .then<Object>((o) => o)
            .catchError((Object e) => e),
      ]);

      expect(results.whereType<Order>().length, 1);
      expect(results.whereType<TradeExecutionException>().length, 1);
      expect(container.read(holdingBySymbolProvider('ITC')), isNull);
      expect(container.read(walletProvider).balance, 100000.00);
      expect(container.read(orderHistoryProvider).length, 2);

      container.dispose();
    });
  });

  group('Storage Tampering & Boundary Edge Cases', () {
    test('rejects tampered order totals (value != price * qty)', () async {
      SharedPreferences.setMockInitialValues({
        AppConstants.orderHistoryKey: jsonEncode([
          {
            'id': 'tampered-1',
            'symbol': 'RELIANCE',
            'side': 'buy',
            'quantity': 10,
            'price': 2450.00,
            'value': 1.00, // Tampered total!
            'status': 'filled',
            'timestamp': DateTime.now().toIso8601String(),
          },
          {
            'id': 'valid-1',
            'symbol': 'ITC',
            'side': 'buy',
            'quantity': 2,
            'price': 445.00,
            'value': 890.00,
            'status': 'filled',
            'timestamp': DateTime.now().toIso8601String(),
          },
        ]),
      });

      final storage = StorageService();
      await storage.init();
      final orders = storage.loadOrderHistorySync();

      expect(orders.length, 1);
      expect(orders.first.id, 'valid-1');
      expect(storage.hasRecoveryWarnings, isTrue);
    });

    test('Watchlist handles out-of-bounds reorder and MarketDataFeed handles post-dispose safety',
        () {
      final w = Watchlist(id: 'w1', name: 'One', stockSymbols: ['TCS']);
      expect(w.reorderStocks(-1, 0).stockSymbols, ['TCS']);
      expect(w.reorderStocks(0, 99).stockSymbols, ['TCS']);
      expect(w.reorderStocks(0, 0, adjusted: true).stockSymbols, ['TCS']);

      final feed = MarketDataFeed.isolated(random: Random(12));
      feed.initialize(startTicking: false);

      // Verify dayLow <= lastPrice <= dayHigh invariant across 500 ticks
      for (var i = 0; i < 500; i++) {
        feed.emitTick();
      }
      for (final s in AppConstants.stockSymbols) {
        final stock = feed.getPrice(s)!;
        expect(stock.dayLow, lessThanOrEqualTo(stock.lastPrice));
        expect(stock.lastPrice, lessThanOrEqualTo(stock.dayHigh));
        expect(stock.lastPrice, greaterThanOrEqualTo(1.0));
      }

      // Calling emitTick/resume after dispose is a safe no-op
      feed.dispose();
      feed.emitTick();
      feed.resume();
      expect(feed.isRunning, isFalse);
    });
  });

  group('Buy/Sell Ticket Adversarial Input Validation (UI)', () {
    late StorageService storage;
    late MarketDataFeed feed;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      storage = StorageService();
      await storage.init();
      feed = MarketDataFeed.isolated(random: Random(41));
      feed.initialize(startTicking: false);
    });

    tearDown(() => feed.dispose());

    testWidgets(
        'blocks fractional, zero, negative, scientific, hex, comma, script, and oversized quantities',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageServiceProvider.overrideWithValue(storage),
            marketDataFeedProvider.overrideWithValue(feed),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const BuySellTicketScreen(initialSymbol: 'ITC'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      const invalidInputs = [
        '0',
        '-0',
        '-5',
        '1.5',
        '0.01',
        '1e2',
        '0x10',
        '1,000',
        'abc',
        '<script>',
        '1000001',
      ];

      for (final input in invalidInputs) {
        await tester.enterText(find.byType(TextFormField), input);
        await tester.pump();
        await tester.tap(find.text('Place Buy Order'));
        await tester.pump();

        // Should never navigate to OrderConfirmationScreen
        expect(find.text('Order Executed'), findsNothing,
            reason: 'Input "$input" should be blocked by validation');
      }
    });
  });
}
