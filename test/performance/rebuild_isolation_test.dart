import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/constants/app_constants.dart';
import 'package:trading_app/core/providers/app_providers.dart';
import 'package:trading_app/core/services/market_data_feed.dart';
import 'package:trading_app/core/services/storage_service.dart';
import 'package:trading_app/features/live_prices/views/live_prices_screen.dart';
import 'package:trading_app/shared/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Realtime Rebuild Isolation & Stress Performance', () {
    late StorageService storage;
    late MarketDataFeed feed;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      storage = StorageService();
      await storage.init();
      feed = MarketDataFeed.isolated(random: Random(99));
      feed.initialize(startTicking: false);
    });

    tearDown(() {
      feed.dispose();
    });

    testWidgets(
        'ticking one stock rebuilds only that symbol cell and skips unheld portfolio recomputations',
        (tester) async {
      final buildCounts = <String, int>{
        for (final s in AppConstants.stockSymbols) s: 0,
      };
      var summaryComputations = 0;
      var sortComputations = 0;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageServiceProvider.overrideWithValue(storage),
            marketDataFeedProvider.overrideWithValue(feed),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) {
                  ref.listen(holdingsSummaryProvider, (_, __) {
                    summaryComputations++;
                  });
                  ref.listen(sortedHoldingSymbolsProvider, (_, __) {
                    sortComputations++;
                  });
                  return ListView(
                    children: AppConstants.stockSymbols.map((symbol) {
                      return Consumer(
                        builder: (context, ref, _) {
                          final stock = ref.watch(stockPriceProvider(symbol));
                          buildCounts[symbol] = (buildCounts[symbol] ?? 0) + 1;
                          return Text(
                              '$symbol:${stock?.lastPrice.toStringAsFixed(2)}');
                        },
                      );
                    }).toList(),
                  );
                },
              ),
            ),
          ),
        ),
      );

      // Buy only RELIANCE and TCS
      final container = ProviderScope.containerOf(
        tester.element(find.byType(ListView)),
      );
      await container.read(holdingsProvider.notifier).buy('RELIANCE', 2, 2450);
      await container.read(holdingsProvider.notifier).buy('TCS', 1, 3850);
      await tester.pump();

      final baselineBuilds = Map<String, int>.from(buildCounts);
      final baselineSummary = summaryComputations;
      final baselineSort = sortComputations;

      // Tick ONLY an unheld stock (AXISBANK)
      feed.emitTick(symbols: ['AXISBANK']);
      await tester.pump(Duration.zero);
      await tester.pump();

      expect(buildCounts['AXISBANK'], baselineBuilds['AXISBANK']! + 1);
      for (final s in AppConstants.stockSymbols) {
        if (s != 'AXISBANK') {
          expect(buildCounts[s], baselineBuilds[s],
              reason: '$s should not rebuild when only AXISBANK ticked');
        }
      }
      expect(summaryComputations, baselineSummary,
          reason: 'Unheld tick must not recompute holdingsSummaryProvider');
      expect(sortComputations, baselineSort,
          reason: 'Unheld tick must not recompute sortedHoldingSymbolsProvider');

      // Now tick ONLY RELIANCE (held stock)
      feed.emitTick(symbols: ['RELIANCE']);
      await tester.pump(Duration.zero);
      await tester.pump();

      expect(buildCounts['RELIANCE'], baselineBuilds['RELIANCE']! + 1);
      for (final s in AppConstants.stockSymbols) {
        if (s != 'RELIANCE' && s != 'AXISBANK') {
          expect(buildCounts[s], baselineBuilds[s],
              reason: '$s should not rebuild when only RELIANCE ticked');
        }
      }
    });

    testWidgets(
        'LivePricesScreen handles 600+ high-frequency stock updates smoothly without errors',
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

      // Open tick rate controls and toggle Stress (50ms)
      await tester.tap(find.byIcon(Icons.tune_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Stress (50ms)'));
      await tester.pump();

      // Simulate 100 bursts of 6+ stocks (600+ stock updates) at 16ms frame cadence
      for (var i = 0; i < 100; i++) {
        feed.emitTick();
        await tester.pump(const Duration(milliseconds: 16));
      }

      // Scroll during rapid updates
      await tester.scrollUntilVisible(
        find.text('AXISBANK'),
        200,
        scrollable: find.descendant(
          of: find.byKey(const ValueKey('live-prices-list')),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('AXISBANK'), findsOneWidget);
      expect(
        feed.getPriceHistory('RELIANCE').length,
        lessThanOrEqualTo(AppConstants.priceHistoryCapacity),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
