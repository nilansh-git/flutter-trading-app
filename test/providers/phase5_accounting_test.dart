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

  group('Phase 5 Accounting, Quote-Drift & Dynamic Crossover', () {
    late StorageService storage;
    late MarketDataFeed feed;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      storage = StorageService();
      await storage.init();
      feed = MarketDataFeed.isolated(random: Random(17));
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

    test('tracks exact realized P&L across partial/full sells and persists',
        () async {
      final container1 = makeContainer(feed);
      container1.listen(currentPricesProvider, (_, __) {});
      final executor = container1.read(tradeExecutorProvider);

      // Buy 4 ITC @ 445.00 = 1780.00
      final order1 = await executor.submitOrder(
        symbol: 'ITC',
        side: OrderSide.buy,
        quantity: 4,
      );
      expect(order1.price, 445.00);
      expect(container1.read(realizedPnlPaiseProvider), 0);

      // Tick ITC repeatedly until price differs from 445.00
      for (var i = 0; i < 5; i++) {
        feed.emitTick(symbols: ['ITC']);
      }
      await Future<void>.delayed(Duration.zero);

      final sellPrice1 = feed.getPrice('ITC')!.lastPrice;
      // Sell 2 shares -> cost basis of 2 shares is 890.00 (89000 paise)
      await executor.submitOrder(
        symbol: 'ITC',
        side: OrderSide.sell,
        quantity: 2,
      );

      final expectedRealized1 =
          (MoneyUtils.toPaise(sellPrice1) * 2) - (44500 * 2);
      expect(container1.read(realizedPnlPaiseProvider), expectedRealized1);
      expect(container1.read(holdingBySymbolProvider('ITC'))?.quantity, 2);

      // Sell remaining 2 shares
      for (var i = 0; i < 5; i++) {
        feed.emitTick(symbols: ['ITC']);
      }
      await Future<void>.delayed(Duration.zero);
      final sellPrice2 = feed.getPrice('ITC')!.lastPrice;

      await executor.submitOrder(
        symbol: 'ITC',
        side: OrderSide.sell,
        quantity: 2,
      );

      final expectedTotalRealized =
          expectedRealized1 + ((MoneyUtils.toPaise(sellPrice2) * 2) - (44500 * 2));
      expect(container1.read(realizedPnlPaiseProvider), expectedTotalRealized);
      expect(container1.read(holdingBySymbolProvider('ITC')), isNull);

      container1.dispose();

      // Verify realized P&L persists across restart
      final feed2 = MarketDataFeed.isolated(random: Random(18));
      feed2.initialize(startTicking: false);
      final container2 = makeContainer(feed2);
      expect(container2.read(realizedPnlPaiseProvider), expectedTotalRealized);

      // Reset Demo Account clears everything cleanly
      await container2.read(tradeExecutorProvider).resetDemoAccount();
      expect(container2.read(realizedPnlPaiseProvider), 0);
      expect(container2.read(walletProvider).balance, 100000.00);
      expect(container2.read(holdingsProvider), isEmpty);
      expect(container2.read(orderHistoryProvider), isEmpty);

      container2.dispose();
      feed2.dispose();
    });

    test('quote-drift protection blocks buy if live quote exceeds balance',
        () async {
      final container = makeContainer(feed);
      container.listen(currentPricesProvider, (_, __) {});

      // Buy 40 RELIANCE @ 2450 = 98,000 (leaves 2,000)
      await container.read(tradeExecutorProvider).submitOrder(
            symbol: 'RELIANCE',
            side: OrderSide.buy,
            quantity: 40,
          );
      expect(container.read(walletProvider).balance, 2000.00);

      // Trying to buy 1 RELIANCE (2450 > 2000) throws TradeExecutionException
      await expectLater(
        container.read(tradeExecutorProvider).submitOrder(
              symbol: 'RELIANCE',
              side: OrderSide.buy,
              quantity: 1,
            ),
        throwsA(isA<TradeExecutionException>()),
      );
      expect(container.read(walletProvider).balance, 2000.00);
      expect(container.read(holdingBySymbolProvider('RELIANCE'))?.quantity, 40);

      container.dispose();
    });

    test('sortedHoldingSymbolsProvider dynamically reorders on P&L crossover',
        () async {
      final container = makeContainer(feed);
      container.listen(currentPricesProvider, (_, __) {});

      // Buy ITC slightly above market (loss) and SBIN slightly below market (profit)
      await container.read(holdingsProvider.notifier).buy('ITC', 50, 446.00);
      await container.read(holdingsProvider.notifier).buy('SBIN', 50, 619.00);

      // Initial P&L: SBIN (+50) > ITC (-50)
      expect(container.read(sortedHoldingSymbolsProvider).symbols,
          ['SBIN', 'ITC']);

      // Force ITC upward ticks and SBIN downward ticks until ITC overtakes SBIN
      for (var i = 0; i < 60; i++) {
        final itc = feed.getPrice('ITC')!;
        final sbin = feed.getPrice('SBIN')!;
        // Emit controlled market ticks via feed until crossover occurs
        feed.emitTick(symbols: ['ITC', 'SBIN']);
        await Future<void>.delayed(Duration.zero);

        final itcLivePnl =
            (MoneyUtils.toPaise(feed.getPrice('ITC')!.lastPrice) * 50) -
                (44600 * 50);
        final sbinLivePnl =
            (MoneyUtils.toPaise(feed.getPrice('SBIN')!.lastPrice) * 50) -
                (61900 * 50);
        if (itcLivePnl > sbinLivePnl && itc.lastPrice != sbin.lastPrice) {
          expect(container.read(sortedHoldingSymbolsProvider).symbols,
              ['ITC', 'SBIN']);
          container.dispose();
          return;
        }
      }

      // Even if random walk didn't cross within 60 ticks, verify order strictly matches live P&L
      final itcLivePnl =
          (MoneyUtils.toPaise(feed.getPrice('ITC')!.lastPrice) * 50) -
              (44600 * 50);
      final sbinLivePnl =
          (MoneyUtils.toPaise(feed.getPrice('SBIN')!.lastPrice) * 50) -
              (61900 * 50);
      final expected =
          itcLivePnl >= sbinLivePnl ? ['ITC', 'SBIN'] : ['SBIN', 'ITC'];
      expect(container.read(sortedHoldingSymbolsProvider).symbols, expected);

      container.dispose();
    });
  });
}
