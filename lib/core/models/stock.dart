import 'dart:math';
import '../utils/money_utils.dart';

/// Represents a stock with its current market data.
class Stock {
  final String symbol;
  final double lastPrice;
  final double previousClose;
  final DateTime lastUpdated;
  final int tickDirection; // 1 = up, -1 = down, 0 = initial/unchanged
  final int tickVersion;
  final double change;
  final double changePercent;
  final bool isUp;

  const Stock({
    required this.symbol,
    required this.lastPrice,
    required this.previousClose,
    required this.lastUpdated,
    this.tickDirection = 0,
    this.tickVersion = 0,
  })  : change = ((lastPrice * 100) - (previousClose * 100)) / 100,
        changePercent = previousClose != 0
            ? ((lastPrice - previousClose) / previousClose) * 100
            : 0,
        isUp = lastPrice >= previousClose;

  /// Create a new stock with an updated price (for price ticks).
  Stock copyWith({
    double? lastPrice,
    DateTime? lastUpdated,
    int? tickDirection,
    int? tickVersion,
  }) {
    final nextPrice =
        lastPrice != null ? MoneyUtils.round2(lastPrice) : this.lastPrice;
    final nextDirection = tickDirection ??
        (nextPrice > this.lastPrice
            ? 1
            : (nextPrice < this.lastPrice ? -1 : 0));
    return Stock(
      symbol: symbol,
      lastPrice: nextPrice,
      previousClose: previousClose,
      lastUpdated: lastUpdated ?? DateTime.now(),
      tickDirection: nextDirection,
      tickVersion: tickVersion ?? this.tickVersion,
    );
  }

  /// Generate a random price tick for mock data using [random] and [volatility].
  Stock generateTick(Random random, {double volatility = 0.008}) {
    // Random walk bounded within +/- volatility around lastPrice, rounded to paise
    final deltaFraction = (random.nextDouble() * 2 - 1) * volatility;
    var nextPaise = MoneyUtils.toPaise(lastPrice * (1 + deltaFraction));
    final currentPaise = MoneyUtils.toPaise(lastPrice);

    // Ensure non-zero move of at least 1 paisa when random walk rounds to same paisa
    if (nextPaise == currentPaise) {
      nextPaise += random.nextBool() ? 1 : -1;
    }
    if (nextPaise < 100) {
      nextPaise = 100; // Minimum ₹1.00
    }

    final newPrice = MoneyUtils.fromPaise(nextPaise);
    final direction =
        nextPaise > currentPaise ? 1 : (nextPaise < currentPaise ? -1 : 0);

    return Stock(
      symbol: symbol,
      lastPrice: newPrice,
      previousClose: previousClose,
      lastUpdated: DateTime.now(),
      tickDirection: direction,
      tickVersion: tickVersion + 1,
    );
  }

  @override
  String toString() =>
      'Stock($symbol: ₹${lastPrice.toStringAsFixed(2)}, ${changePercent >= 0 ? '+' : ''}${changePercent.toStringAsFixed(2)}%)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Stock &&
          runtimeType == other.runtimeType &&
          symbol == other.symbol &&
          lastPrice == other.lastPrice &&
          previousClose == other.previousClose &&
          tickDirection == other.tickDirection &&
          tickVersion == other.tickVersion;

  @override
  int get hashCode => Object.hash(
        symbol,
        lastPrice,
        previousClose,
        tickDirection,
        tickVersion,
      );
}
