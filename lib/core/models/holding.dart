import '../utils/money_utils.dart';

/// Represents a stock holding in the portfolio with exact paise cost basis.
class Holding {
  final String symbol;
  final int quantity;
  final int totalInvestedPaise;
  final double lastPrice;

  const Holding({
    required this.symbol,
    required this.quantity,
    required this.totalInvestedPaise,
    required this.lastPrice,
  });

  factory Holding.fromPurchase({
    required String symbol,
    required int quantity,
    required double buyPrice,
    double? lastPrice,
  }) {
    if (quantity <= 0) {
      throw ArgumentError.value(quantity, 'quantity', 'Must be positive');
    }
    final unitPaise = MoneyUtils.toPaise(buyPrice);
    if (unitPaise <= 0) {
      throw ArgumentError.value(buyPrice, 'buyPrice', 'Must be positive');
    }
    return Holding(
      symbol: symbol,
      quantity: quantity,
      totalInvestedPaise: unitPaise * quantity,
      lastPrice: MoneyUtils.round2(lastPrice ?? buyPrice),
    );
  }

  double get totalInvested => MoneyUtils.fromPaise(totalInvestedPaise);

  double get averageCost =>
      quantity > 0 ? MoneyUtils.fromPaise((totalInvestedPaise / quantity).round()) : 0.0;

  int get currentValuePaise => MoneyUtils.toPaise(lastPrice) * quantity;
  double get currentValue => MoneyUtils.fromPaise(currentValuePaise);

  int get pnlPaise => currentValuePaise - totalInvestedPaise;
  double get pnl => MoneyUtils.fromPaise(pnlPaise);

  double get pnlPercent =>
      totalInvestedPaise != 0 ? (pnlPaise / totalInvestedPaise) * 100 : 0.0;

  bool get isProfit => pnlPaise >= 0;
  bool get isEmpty => quantity <= 0;

  Holding copyWith({
    int? quantity,
    int? totalInvestedPaise,
    double? lastPrice,
  }) {
    return Holding(
      symbol: symbol,
      quantity: quantity ?? this.quantity,
      totalInvestedPaise: totalInvestedPaise ?? this.totalInvestedPaise,
      lastPrice: lastPrice != null ? MoneyUtils.round2(lastPrice) : this.lastPrice,
    );
  }

  Holding addQuantity(int additionalQuantity, double buyPrice) {
    if (additionalQuantity <= 0) {
      throw ArgumentError.value(
          additionalQuantity, 'additionalQuantity', 'Must be positive');
    }
    final unitPaise = MoneyUtils.toPaise(buyPrice);
    if (unitPaise <= 0) {
      throw ArgumentError.value(buyPrice, 'buyPrice', 'Must be positive');
    }
    final addedPaise = unitPaise * additionalQuantity;
    return Holding(
      symbol: symbol,
      quantity: quantity + additionalQuantity,
      totalInvestedPaise: totalInvestedPaise + addedPaise,
      lastPrice: lastPrice,
    );
  }

  Holding removeQuantity(int sellQuantity) {
    if (sellQuantity <= 0 || sellQuantity > quantity) {
      throw RangeError.range(sellQuantity, 1, quantity, 'sellQuantity');
    }
    final newQuantity = quantity - sellQuantity;
    if (newQuantity == 0) {
      return Holding(
        symbol: symbol,
        quantity: 0,
        totalInvestedPaise: 0,
        lastPrice: lastPrice,
      );
    }
    // Preserve average cost basis proportionally using exact integer rounding.
    final remainingInvestedPaise =
        ((totalInvestedPaise * newQuantity) / quantity).round();
    return Holding(
      symbol: symbol,
      quantity: newQuantity,
      totalInvestedPaise: remainingInvestedPaise,
      lastPrice: lastPrice,
    );
  }

  Map<String, dynamic> toJson() => {
        'symbol': symbol,
        'quantity': quantity,
        'totalInvestedPaise': totalInvestedPaise,
        'averageCost': averageCost,
        'lastPrice': lastPrice,
      };

  factory Holding.fromJson(Map<String, dynamic> json) {
    final qty = (json['quantity'] as num).toInt();
    final investedPaise = json['totalInvestedPaise'] != null
        ? (json['totalInvestedPaise'] as num).toInt()
        : (MoneyUtils.toPaise((json['averageCost'] as num).toDouble()) * qty);
    return Holding(
      symbol: json['symbol'] as String,
      quantity: qty,
      totalInvestedPaise: investedPaise,
      lastPrice: MoneyUtils.round2((json['lastPrice'] as num).toDouble()),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Holding &&
          runtimeType == other.runtimeType &&
          symbol == other.symbol &&
          quantity == other.quantity &&
          totalInvestedPaise == other.totalInvestedPaise &&
          lastPrice == other.lastPrice;

  @override
  int get hashCode =>
      Object.hash(symbol, quantity, totalInvestedPaise, lastPrice);

  @override
  String toString() =>
      'Holding($symbol: $quantity @ ₹${averageCost.toStringAsFixed(2)} avg, LTP: ₹${lastPrice.toStringAsFixed(2)}, P&L: ${pnl >= 0 ? '+' : ''}₹${pnl.toStringAsFixed(2)} (${pnlPercent >= 0 ? '+' : ''}${pnlPercent.toStringAsFixed(2)}%))';
}
