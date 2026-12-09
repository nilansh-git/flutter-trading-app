import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/constants/app_constants.dart';
import 'package:trading_app/core/models/holding.dart';
import 'package:trading_app/core/models/order.dart';
import 'package:trading_app/core/models/wallet.dart';
import 'package:trading_app/core/models/watchlist.dart';
import 'package:trading_app/core/services/market_data_feed.dart';
import 'package:trading_app/core/utils/money_utils.dart';

void main() {
  group('MoneyUtils', () {
    test('avoids floating-point drift on decimal additions and multiplications',
        () {
      expect(MoneyUtils.add(0.1, 0.2), 0.30);
      expect(MoneyUtils.multiply(2450.15, 3), 7350.45);
      expect(MoneyUtils.subtract(100000.00, 7350.45), 92649.55);
    });
  });

  group('Watchlist', () {
    test('supports add, remove, reorder (unadjusted and adjusted), and JSON',
        () {
      final w = Watchlist(
        id: 'w1',
        name: 'Tech',
        stockSymbols: const ['TCS', 'INFY', 'RELIANCE'],
      );

      // Standard onReorder: dragging index 0 down to end (newIndex == 3)
      final movedEnd = w.reorderStocks(0, 3);
      expect(movedEnd.stockSymbols, ['INFY', 'RELIANCE', 'TCS']);

      // Standard onReorder: dragging index 2 up to index 0
      final movedTop = movedEnd.reorderStocks(2, 0);
      expect(movedTop.stockSymbols, ['TCS', 'INFY', 'RELIANCE']);

      // Adjusted onReorderItem: dragging index 0 to index 2
      final movedAdjusted = w.reorderStocks(0, 2, adjusted: true);
      expect(movedAdjusted.stockSymbols, ['INFY', 'RELIANCE', 'TCS']);

      // Duplicate add is ignored, remove works
      expect(w.addStock('TCS').stockSymbols.length, 3);
      expect(w.removeStock('INFY').stockSymbols, ['TCS', 'RELIANCE']);

      final roundtrip = Watchlist.fromJson(movedAdjusted.toJson());
      expect(roundtrip, movedAdjusted);
    });
  });

  group('Holding & Wallet', () {
    test('computes exact cost basis and partial/full sell', () {
      var h = Holding.fromPurchase(
        symbol: 'INFY',
        quantity: 2,
        buyPrice: 1650.25,
      );
      expect(h.totalInvested, 3300.50);
      expect(h.averageCost, 1650.25);

      h = h.addQuantity(2, 1660.75);
      expect(h.quantity, 4);
      expect(h.totalInvested, 6622.00);
      expect(h.averageCost, 1655.50);

      final partial = h.removeQuantity(1);
      expect(partial.quantity, 3);
      expect(partial.isEmpty, false);

      final full = partial.removeQuantity(3);
      expect(full.isEmpty, true);
      expect(full.quantity, 0);

      final roundtrip = Holding.fromJson(h.toJson());
      expect(roundtrip, h);
    });

    test('wallet checks exact balance in paise', () {
      final wallet = Wallet(balance: 1000.10, initialBalance: 1000.10);
      expect(wallet.hasSufficientBalance(1000.10), true);
      expect(wallet.hasSufficientBalance(1000.11), false);

      final afterDeduct = wallet.deduct(445.05);
      expect(afterDeduct.balance, 555.05);

      final afterAdd = afterDeduct.add(445.05);
      expect(afterAdd.balance, 1000.10);
    });
  });

  group('Stock & MarketDataFeed', () {
    test('initializes all 10 stocks and emits distinct ticks', () async {
      final feed = MarketDataFeed.isolated(random: Random(42));
      feed.initialize(startTicking: false);

      expect(feed.currentPrices.keys, containsAll(AppConstants.stockSymbols));
      expect(feed.currentPrices.length, 10);

      final before = feed.getPrice('RELIANCE')!;
      final streamFuture = feed.priceStream.first;
      feed.emitTick(symbols: ['RELIANCE']);
      final update = await streamFuture;

      final after = update['RELIANCE']!;
      expect(after.tickVersion, before.tickVersion + 1);
      expect(after.tickDirection, isNot(0));
      expect(after == before, false);

      // Verify Order serialization too
      final order = Order(
        symbol: 'RELIANCE',
        side: OrderSide.buy,
        quantity: 2,
        price: after.lastPrice,
      );
      final parsedOrder = Order.fromJson(order.toJson());
      expect(parsedOrder.value, MoneyUtils.multiply(after.lastPrice, 2));

      feed.dispose();
    });
  });
}
