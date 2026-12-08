import 'package:uuid/uuid.dart';
import '../utils/money_utils.dart';

enum OrderSide { buy, sell }

enum OrderStatus { pending, filled, rejected, cancelled }

class Order {
  final String id;
  final String symbol;
  final OrderSide side;
  final int quantity;
  final double price; // Execution price (LTP at submission)
  final double value; // Exact quantity * price
  final OrderStatus status;
  final DateTime timestamp;
  final String? rejectionReason;

  Order({
    String? id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required double price,
    double? value,
    this.status = OrderStatus.filled,
    DateTime? timestamp,
    this.rejectionReason,
  })  : id = id ?? const Uuid().v4(),
        price = MoneyUtils.round2(price),
        value = value != null
            ? MoneyUtils.round2(value)
            : MoneyUtils.multiply(price, quantity),
        timestamp = timestamp ?? DateTime.now();

  Order copyWith({
    OrderStatus? status,
    String? rejectionReason,
  }) {
    return Order(
      id: id,
      symbol: symbol,
      side: side,
      quantity: quantity,
      price: price,
      value: value,
      status: status ?? this.status,
      timestamp: timestamp,
      rejectionReason: rejectionReason ?? this.rejectionReason,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'symbol': symbol,
        'side': side.name,
        'quantity': quantity,
        'price': price,
        'value': value,
        'status': status.name,
        'timestamp': timestamp.toIso8601String(),
        'rejectionReason': rejectionReason,
      };

  factory Order.fromJson(Map<String, dynamic> json) => Order(
        id: json['id'] as String,
        symbol: json['symbol'] as String,
        side: OrderSide.values.firstWhere((e) => e.name == json['side']),
        quantity: (json['quantity'] as num).toInt(),
        price: (json['price'] as num).toDouble(),
        value: (json['value'] as num).toDouble(),
        status: OrderStatus.values.firstWhere((e) => e.name == json['status']),
        timestamp: DateTime.parse(json['timestamp'] as String),
        rejectionReason: json['rejectionReason'] as String?,
      );

  @override
  String toString() =>
      'Order(${side.name.toUpperCase()} $quantity $symbol @ ₹${price.toStringAsFixed(2)} = ₹${value.toStringAsFixed(2)})';
}
