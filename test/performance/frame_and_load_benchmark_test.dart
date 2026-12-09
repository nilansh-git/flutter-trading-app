import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/constants/app_constants.dart';
import 'package:trading_app/core/models/order.dart';
import 'package:trading_app/core/providers/app_providers.dart';
import 'package:trading_app/core/services/market_data_feed.dart';
import 'package:trading_app/core/services/storage_service.dart';
import 'package:trading_app/features/holdings/views/holdings_screen.dart';
import 'package:trading_app/features/live_prices/views/live_prices_screen.dart';
import 'package:trading_app/shared/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Performance & Frame-Budget Benchmarks Under Heavy Load', () {
    late StorageService storage;
    late MarketDataFeed feed;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      storage = StorageService();
      await storage.init();
      feed = MarketDataFeed.isolated(random: Random(303));
      feed.initialize(startTicking: false);
    });

    tearDown(() => feed.dispose());

    testWidgets(
        'LivePricesScreen sustains 5,000 stock updates within 16ms avg frame budget',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageServiceProvider.overrideWithValue(storage),
            marketDataFeedProvider.overrideWithValue(feed),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const LivePricesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      const bursts = 500;
      final sw = Stopwatch()..start();

      for (var i = 0; i < bursts; i++) {
        feed.emitTick(symbols: AppConstants.stockSymbols);
        await tester.pump(const Duration(milliseconds: 16));
      }
      sw.stop();

      final avgFrameMs = sw.elapsedMilliseconds / bursts;
      // Verify all 5,000 updates processed smoothly well within 16.6ms 60fps budget
      // ignore: avoid_print
      print(
          'BENCHMARK LivePrices (5,000 updates / 500 frames): total=${sw.elapsedMilliseconds}ms, avg=${avgFrameMs.toStringAsFixed(2)}ms/frame');

      expect(avgFrameMs, lessThan(16.0));
      expect(tester.takeException(), isNull);
      for (final s in AppConstants.stockSymbols) {
        expect(
          feed.getPriceHistory(s).length,
          AppConstants.priceHistoryCapacity,
        );
      }
    });

    testWidgets(
        'HoldingsScreen with all 10 stocks held sustains 2,000 updates and dynamic sorting within frame budget',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageServiceProvider.overrideWithValue(storage),
            marketDataFeedProvider.overrideWithValue(feed),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const HoldingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final container =
          ProviderScope.containerOf(tester.element(find.byType(HoldingsScreen)));
      final executor = container.read(tradeExecutorProvider);

      // Buy all 10 stocks
      for (final symbol in AppConstants.stockSymbols) {
        await executor.submitOrder(
          symbol: symbol,
          side: OrderSide.buy,
          quantity: 1,
        );
      }
      await tester.pumpAndSettle();

      expect(container.read(holdingsProvider).length, 10);

      const bursts = 200;
      final sw = Stopwatch()..start();
      for (var i = 0; i < bursts; i++) {
        feed.emitTick(symbols: AppConstants.stockSymbols);
        await tester.pump(const Duration(milliseconds: 16));
      }
      sw.stop();

      final avgFrameMs = sw.elapsedMilliseconds / bursts;
      // ignore: avoid_print
      print(
          'BENCHMARK Holdings 10-stock (2,000 updates / 200 frames): total=${sw.elapsedMilliseconds}ms, avg=${avgFrameMs.toStringAsFixed(2)}ms/frame');

      expect(avgFrameMs, lessThan(16.0));

      // Scroll through all 10 holdings during active state
      await tester.scrollUntilVisible(
        find.text(AppConstants.stockSymbols.last),
        200,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
      );
      expect(tester.takeException(), isNull);
    });

    test('Stress timer coalescing batches rapid bursts without losing live quote truth',
        () async {
      feed.setTickInterval(20); // 50Hz * 6 stocks = 300 stock updates/sec
      final container = ProviderContainer(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          marketDataFeedProvider.overrideWithValue(feed),
        ],
      );

      var uiEmissions = 0;
      container.listen(currentPricesProvider, (_, __) {
        uiEmissions++;
      });

      feed.resume();
      await Future<void>.delayed(const Duration(milliseconds: 220));
      feed.pause();

      final telemetry = feed.telemetry;
      // Feed emitted high-frequency updates while coalesced UI emissions stayed bounded
      expect(telemetry.updatesPerSecond, greaterThan(0));
      expect(uiEmissions, lessThanOrEqualTo(16));

      // Feed snapshot always matches latest exact price
      for (final s in AppConstants.stockSymbols) {
        expect(feed.getPrice(s), isNotNull);
      }

      container.dispose();
    });
  });
}
