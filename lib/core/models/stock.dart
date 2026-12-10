import 'dart:math';
import '../utils/money_utils.dart';

/// Represents a stock with its current market data and intraday range.
class Stock {
  final String symbol;
  final double lastPrice;
  final double previousClose;
  final double dayHigh;
  final double dayLow;
  final DateTime lastUpdated;
  final int tickDirection; // 1 = up, -1 = down, 0 = initial/unchanged
  final int tickVersion;

  const Stock({
    required this.symbol,
    required this.lastPrice,
    required this.previousClose,
    double? dayHigh,
    double? dayLow,
    required this.lastUpdated,
    this.tickDirection = 0,
    this.tickVersion = 0,
  })  : dayHigh = dayHigh ?? lastPrice,
        dayLow = dayLow ?? lastPrice;

  int get changePaise =>
      MoneyUtils.toPaise(lastPrice) - MoneyUtils.toPaise(previousClose);

  double get change => MoneyUtils.fromPaise(changePaise);

  double get changePercent {
    final prevPaise = MoneyUtils.toPaise(previousClose);
    if (prevPaise == 0) return 0.0;
    return (changePaise / prevPaise) * 100;
  }

  bool get isUp => changePaise >= 0;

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
      dayHigh: max(dayHigh, nextPrice),
      dayLow: min(dayLow, nextPrice),
      lastUpdated: lastUpdated ?? DateTime.now(),
      tickDirection: nextDirection,
      tickVersion: tickVersion ?? this.tickVersion,
    );
  }

  /// Generate a random price tick for mock data using [random] and [volatility].
  Stock generateTick(Random random, {double volatility = 0.008}) {
    final deltaFraction = (random.nextDouble() * 2 - 1) * volatility;
    var nextPaise = MoneyUtils.toPaise(lastPrice * (1 + deltaFraction));
    final currentPaise = MoneyUtils.toPaise(lastPrice);

    if (nextPaise == currentPaise) {
      nextPaise += random.nextBool() ? 1 : -1;
    }
    if (nextPaise < 100) {
      nextPaise = 100;
    }

    final newPrice = MoneyUtils.fromPaise(nextPaise);
    final direction =
        nextPaise > currentPaise ? 1 : (nextPaise < currentPaise ? -1 : 0);

    return Stock(
      symbol: symbol,
      lastPrice: newPrice,
      previousClose: previousClose,
      dayHigh: max(dayHigh, newPrice),
      dayLow: min(dayLow, newPrice),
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
          dayHigh == other.dayHigh &&
          dayLow == other.dayLow &&
          tickDirection == other.tickDirection &&
          tickVersion == other.tickVersion;

  @override
  int get hashCode => Object.hash(
        symbol,
        lastPrice,
        previousClose,
        dayHigh,
        dayLow,
        tickDirection,
        tickVersion,
      );
}
