import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/constants/app_constants.dart';
import 'package:trading_app/core/providers/app_providers.dart';
import 'package:trading_app/core/services/market_data_feed.dart';
import 'package:trading_app/core/services/storage_service.dart';
import 'package:trading_app/core/utils/money_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
      '1,000 sequential trades and price ticks maintain zero paise drift and exact summary parity',
      () async {
    SharedPreferences.setMockInitialValues({});
    final storage = StorageService();
    await storage.init();

    final rng = Random(2026);
    final feed = MarketDataFeed.isolated(random: rng);
    feed.initialize(startTicking: false);

    final container = ProviderContainer(
      overrides: [
        storageServiceProvider.overrideWithValue(storage),
        marketDataFeedProvider.overrideWithValue(feed),
      ],
    );
    // Keep currentPricesProvider active
    container.listen(currentPricesProvider, (_, __) {});

    final walletNotifier = container.read(walletProvider.notifier);
    final holdingsNotifier = container.read(holdingsProvider.notifier);

    for (var step = 0; step < 1000; step++) {
      // Emit random market tick every step
      feed.emitTick();
      await Future<void>.delayed(Duration.zero);

      final symbol =
          AppConstants.stockSymbols[rng.nextInt(AppConstants.stockSymbols.length)];
      final liveStock = feed.getPrice(symbol)!;
      final existing = container.read(holdingBySymbolProvider(symbol));

      if (rng.nextBool() || existing == null) {
        final qty = 1 + rng.nextInt(5);
        final cost = MoneyUtils.multiply(liveStock.lastPrice, qty);
        if (container.read(walletProvider).hasSufficientBalance(cost)) {
          final deducted = await walletNotifier.deduct(cost);
          expect(deducted, isTrue);
          await holdingsNotifier.buy(symbol, qty, liveStock.lastPrice);
        }
      } else {
        final sellQty = 1 + rng.nextInt(existing.quantity);
        final proceeds = MoneyUtils.multiply(liveStock.lastPrice, sellQty);
        await holdingsNotifier.sell(symbol, sellQty);
        await walletNotifier.add(proceeds);
      }

      // Verify invariants on every single iteration
      final wallet = container.read(walletProvider);
      expect(wallet.balancePaise, greaterThanOrEqualTo(0));

      final holdings = container.read(holdingsProvider).values;
      var expectedInvestedPaise = 0;
      var expectedCurrentPaise = 0;

      for (final h in holdings) {
        final price = feed.getPrice(h.symbol)!.lastPrice;
        expectedInvestedPaise += h.totalInvestedPaise;
        expectedCurrentPaise += MoneyUtils.toPaise(price) * h.quantity;
      }

      final summary = container.read(holdingsSummaryProvider);
      expect(summary.totalInvestedPaise, expectedInvestedPaise);
      expect(summary.totalCurrentValuePaise, expectedCurrentPaise);
      expect(
        summary.totalPnlPaise,
        expectedCurrentPaise - expectedInvestedPaise,
      );
    }

    container.dispose();
    feed.dispose();
  });
}
