import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/models/order.dart';
import 'package:trading_app/core/providers/app_providers.dart';
import 'package:trading_app/core/services/market_data_feed.dart';
import 'package:trading_app/core/services/storage_service.dart';
import 'package:trading_app/core/utils/money_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Providers & Persistence', () {
    late StorageService storage;
    late MarketDataFeed feed;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      storage = StorageService();
      await storage.init();
      feed = MarketDataFeed.isolated(random: Random(7));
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

    test('persists watchlists, wallet, holdings, and orders across restarts',
        () async {
      final container1 = makeContainer(feed);
      // Trigger async loads
      container1.read(watchlistsProvider);
      container1.read(walletProvider);
      container1.read(holdingsProvider);
      container1.read(orderHistoryProvider);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final wlNotifier = container1.read(watchlistsProvider.notifier);
      final created = await wlNotifier.createWatchlist('Banking');
      await wlNotifier.addStockToWatchlist(created.id, 'HDFCBANK');
      await wlNotifier.addStockToWatchlist(created.id, 'ICICIBANK');
      await wlNotifier.reorderStocks(created.id, 0, 1, adjusted: true);

      // Buy 2 ITC @ 445.00
      const buyPrice = 445.00;
      const buyQty = 2;
      final buyValue = MoneyUtils.multiply(buyPrice, buyQty);
      expect(await container1.read(walletProvider.notifier).deduct(buyValue),
          true);
      await container1
          .read(holdingsProvider.notifier)
          .buy('ITC', buyQty, buyPrice);
      await container1.read(orderHistoryProvider.notifier).addOrder(
            Order(
              symbol: 'ITC',
              side: OrderSide.buy,
              quantity: buyQty,
              price: buyPrice,
            ),
          );

      container1.dispose();

      // Simulate app restart with new feed and container
      final feed2 = MarketDataFeed.isolated(random: Random(9));
      feed2.initialize(startTicking: false);
      final container2 = makeContainer(feed2);
      container2.read(watchlistsProvider);
      container2.read(walletProvider);
      container2.read(holdingsProvider);
      container2.read(orderHistoryProvider);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final restoredWatchlists = container2.read(watchlistsProvider);
      final banking = restoredWatchlists.firstWhere((w) => w.name == 'Banking');
      expect(banking.stockSymbols, ['ICICIBANK', 'HDFCBANK']);

      expect(container2.read(walletProvider).balance, 100000.00 - 890.00);
      expect(container2.read(holdingsProvider)['ITC']?.quantity, 2);
      expect(container2.read(orderHistoryProvider).length, 1);

      container2.dispose();
      feed2.dispose();
    });

    test('holdings sorting updates dynamically and summary matches rows',
        () async {
      final container = makeContainer(feed);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final holdingsNotifier = container.read(holdingsProvider.notifier);
      // Buy ITC at starting price (445) and SBIN at starting price (620)
      await holdingsNotifier.buy('ITC', 10, 445.00);
      // Buy SBIN above market so it starts at a loss compared to 620.00
      await holdingsNotifier.buy('SBIN', 10, 650.00);

      // Default sort is P&L descending -> ITC (0 P&L) should rank before SBIN (-300 P&L)
      var order = container.read(sortedHoldingSymbolsProvider);
      expect(order.symbols, ['ITC', 'SBIN']);

      // Verify summary matches exact sum of row values
      final summary = container.read(holdingsSummaryProvider);
      expect(summary.totalInvested, 4450.00 + 6500.00);
      expect(summary.totalCurrentValue, 4450.00 + 6200.00);
      expect(summary.totalPnl, -300.00);

      // Switch sort to Symbol A-Z
      container.read(holdingsSortProvider.notifier).state =
          HoldingsSortOption.symbolAsc;
      order = container.read(sortedHoldingSymbolsProvider);
      expect(order.symbols, ['ITC', 'SBIN']);

      // Switch sort to Current Value descending -> SBIN (6200) > ITC (4450)
      container.read(holdingsSortProvider.notifier).state =
          HoldingsSortOption.valueDesc;
      order = container.read(sortedHoldingSymbolsProvider);
      expect(order.symbols, ['SBIN', 'ITC']);

      container.dispose();
    });
  });
}
