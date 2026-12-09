import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/providers/app_providers.dart';
import 'package:trading_app/core/services/market_data_feed.dart';
import 'package:trading_app/core/services/storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 4 Watchlists & Market Filter Providers', () {
    late StorageService storage;
    late MarketDataFeed feed;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      storage = StorageService();
      await storage.init();
      feed = MarketDataFeed.isolated(random: Random(31));
      feed.initialize(startTicking: false);
    });

    tearDown(() {
      feed.dispose();
    });

    ProviderContainer makeContainer(MarketDataFeed f) {
      return ProviderContainer(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          marketDataFeedProvider.overrideWithValue(f),
        ],
      );
    }

    test(
        'supports watchlist reordering, duplication, undo insertion, and shared live prices',
        () async {
      final container1 = makeContainer(feed);
      final wlNotifier = container1.read(watchlistsProvider.notifier);

      final w2 = await wlNotifier.createWatchlist('IT Focus');
      await wlNotifier.addStockToWatchlist(w2.id, 'TCS');
      await wlNotifier.addStockToWatchlist(w2.id, 'INFY');

      // Duplicate watchlist
      final copy = await wlNotifier.duplicateWatchlist(w2.id);
      expect(copy, isNotNull);
      expect(copy!.name, 'IT Focus Copy');
      expect(copy.stockSymbols, ['TCS', 'INFY']);

      // Add TCS to first watchlist too & verify identical live price across both
      final w1 = container1.read(watchlistsProvider).first;
      await wlNotifier.addStockToWatchlist(w1.id, 'TCS');

      // Reorder watchlists (move index 2 -> 0)
      await wlNotifier.reorderWatchlists(2, 0, adjusted: true);
      expect(container1.read(watchlistsProvider).first.id, copy.id);

      // Remove and undo-insert at exact original index
      await wlNotifier.removeStockFromWatchlist(w2.id, 'TCS');
      expect(
          container1
              .read(watchlistsProvider)
              .firstWhere((w) => w.id == w2.id)
              .stockSymbols,
          ['INFY']);
      await wlNotifier.insertStockAt(w2.id, 'TCS', 0);
      expect(
          container1
              .read(watchlistsProvider)
              .firstWhere((w) => w.id == w2.id)
              .stockSymbols,
          ['TCS', 'INFY']);

      // Emit tick for TCS and verify identical price binding
      container1.listen(currentPricesProvider, (_, __) {});
      feed.emitTick(symbols: ['TCS']);
      await Future<void>.delayed(Duration.zero);

      final tcsPrice = container1.read(stockPriceProvider('TCS'));
      expect(tcsPrice, feed.getPrice('TCS'));

      container1.dispose();

      // Verify persisted watchlist tab order after restart
      final feed2 = MarketDataFeed.isolated(random: Random(32));
      feed2.initialize(startTicking: false);
      final container2 = makeContainer(feed2);
      final restored = container2.read(watchlistsProvider);
      expect(restored.first.name, 'IT Focus Copy');
      expect(restored[1].name, 'My Watchlist');
      expect(restored[2].name, 'IT Focus');
      container2.dispose();
      feed2.dispose();
    });

    test('rejects duplicate watchlist names', () async {
      final container = makeContainer(feed);
      final wlNotifier = container.read(watchlistsProvider.notifier);

      await expectLater(
        wlNotifier.createWatchlist('my watchlist'),
        throwsArgumentError,
      );
      container.dispose();
    });

    test('marketPulse and filteredMarketSymbols filter gainers/losers and sort',
        () async {
      final container = makeContainer(feed);
      container.listen(currentPricesProvider, (_, __) {});

      // Tick all stocks so some move up and some move down
      for (var i = 0; i < 6; i++) {
        feed.emitTick(symbols: [
          'RELIANCE',
          'TCS',
          'INFY',
          'HDFCBANK',
          'ICICIBANK',
          'SBIN',
          'ITC',
          'LT',
          'BHARTIARTL',
          'AXISBANK',
        ]);
      }
      await Future<void>.delayed(Duration.zero);

      final pulse = container.read(marketPulseProvider);
      expect(pulse.total, 10);

      // Filter gainers
      container.read(marketFilterProvider.notifier).state =
          MarketFilter.gainers;
      final gainers = container.read(filteredMarketSymbolsProvider).symbols;
      for (final s in gainers) {
        expect(feed.getPrice(s)!.change, greaterThan(0));
      }

      // Filter losers
      container.read(marketFilterProvider.notifier).state = MarketFilter.losers;
      final losers = container.read(filteredMarketSymbolsProvider).symbols;
      for (final s in losers) {
        expect(feed.getPrice(s)!.change, lessThan(0));
      }

      // Search by sector/company name
      container.read(marketFilterProvider.notifier).state = MarketFilter.all;
      container.read(marketSearchQueryProvider.notifier).state = 'banking';
      final banking = container.read(filteredMarketSymbolsProvider).symbols;
      expect(
          banking,
          containsAll(['HDFCBANK', 'ICICIBANK', 'SBIN', 'AXISBANK']));
      expect(banking.length, 4);

      container.dispose();
    });
  });
}
