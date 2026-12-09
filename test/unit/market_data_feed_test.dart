import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/constants/app_constants.dart';
import 'package:trading_app/core/services/market_data_feed.dart';

void main() {
  group('MarketDataFeed rolling history, telemetry & lifecycle', () {
    test('caps rolling price history at capacity and tracks telemetry', () {
      final feed = MarketDataFeed.isolated(random: Random(11));
      feed.initialize(startTicking: false);

      expect(feed.getPriceHistory('RELIANCE').length, 1);

      for (var i = 0; i < AppConstants.priceHistoryCapacity + 15; i++) {
        feed.emitTick(symbols: ['RELIANCE', 'TCS']);
      }

      final history = feed.getPriceHistory('RELIANCE');
      expect(history.length, AppConstants.priceHistoryCapacity);
      expect(history.last, feed.getPrice('RELIANCE')!.lastPrice);

      final telemetry = feed.telemetry;
      expect(
          telemetry.ticksPerSecond, AppConstants.priceHistoryCapacity + 15);
      expect(telemetry.updatesPerSecond,
          (AppConstants.priceHistoryCapacity + 15) * 2);
      expect(telemetry.isRunning, isFalse);

      feed.dispose();
    });

    test('pause and resume toggle isRunning cleanly and clamp tick interval',
        () {
      final feed = MarketDataFeed.isolated(random: Random(22));
      feed.initialize(startTicking: true);
      expect(feed.isRunning, isTrue);

      feed.setTickInterval(2);
      expect(feed.tickIntervalMs, 10);

      feed.setTickInterval(999999);
      expect(feed.tickIntervalMs, 10000);

      feed.pause();
      expect(feed.isRunning, isFalse);

      feed.resume();
      expect(feed.isRunning, isTrue);

      feed.dispose();
      expect(feed.isRunning, isFalse);
    });
  });
}
