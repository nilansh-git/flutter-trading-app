import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

/// Represents a user-created watchlist containing stocks.
class Watchlist {
  final String id;
  final String name;
  final List<String> stockSymbols; // Ordered list of stock symbols
  final DateTime createdAt;
  final DateTime updatedAt;

  Watchlist({
    String? id,
    required this.name,
    List<String>? stockSymbols,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? const Uuid().v4(),
        stockSymbols = List.unmodifiable(stockSymbols ?? const []),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Watchlist copyWith({
    String? name,
    List<String>? stockSymbols,
    DateTime? updatedAt,
  }) {
    return Watchlist(
      id: id,
      name: name ?? this.name,
      stockSymbols: stockSymbols ?? this.stockSymbols,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Watchlist addStock(String symbol) {
    if (stockSymbols.contains(symbol)) return this;
    return copyWith(
      stockSymbols: [...stockSymbols, symbol],
    );
  }

  Watchlist removeStock(String symbol) {
    if (!stockSymbols.contains(symbol)) return this;
    return copyWith(
      stockSymbols: stockSymbols.where((s) => s != symbol).toList(),
    );
  }

  /// Reorders stocks. When [adjusted] is false (default, `onReorder` semantics),
  /// [newIndex] is decremented when dragging downward. When [adjusted] is true
  /// (`onReorderItem` semantics), [newIndex] is already adjusted after removal.
  Watchlist reorderStocks(int oldIndex, int newIndex, {bool adjusted = false}) {
    if (oldIndex < 0 || oldIndex >= stockSymbols.length) return this;
    final maxNew = adjusted ? stockSymbols.length - 1 : stockSymbols.length;
    if (newIndex < 0 || newIndex > maxNew) return this;

    var targetIndex = newIndex;
    if (!adjusted && oldIndex < targetIndex) {
      targetIndex -= 1;
    }
    if (targetIndex == oldIndex) return this;

    final newList = List<String>.from(stockSymbols);
    final item = newList.removeAt(oldIndex);
    newList.insert(targetIndex, item);
    return copyWith(stockSymbols: newList);
  }

  bool get isEmpty => stockSymbols.isEmpty;
  int get length => stockSymbols.length;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'stockSymbols': stockSymbols,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Watchlist.fromJson(Map<String, dynamic> json) => Watchlist(
        id: json['id'] as String,
        name: json['name'] as String,
        stockSymbols: List<String>.from(json['stockSymbols'] as List),
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
      );

  @override
  String toString() => 'Watchlist($name: ${stockSymbols.join(', ')})';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Watchlist &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          listEquals(stockSymbols, other.stockSymbols);

  @override
  int get hashCode => Object.hash(id, name, Object.hashAll(stockSymbols));
}
