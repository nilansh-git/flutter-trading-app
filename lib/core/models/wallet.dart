import '../utils/money_utils.dart';

/// Represents the user's wallet with exact paise balance and margin.
class Wallet {
  final int balancePaise;
  final int initialBalancePaise;

  const Wallet._({
    required this.balancePaise,
    required this.initialBalancePaise,
  });

  factory Wallet({
    required double balance,
    required double initialBalance,
  }) {
    return Wallet._(
      balancePaise: MoneyUtils.toPaise(balance),
      initialBalancePaise: MoneyUtils.toPaise(initialBalance),
    );
  }

  double get balance => MoneyUtils.fromPaise(balancePaise);
  double get initialBalance => MoneyUtils.fromPaise(initialBalancePaise);
  double get availableMargin => balance;
  double get totalPnl => MoneyUtils.fromPaise(balancePaise - initialBalancePaise);
  double get totalPnlPercent => initialBalancePaise != 0
      ? ((balancePaise - initialBalancePaise) / initialBalancePaise) * 100
      : 0;

  Wallet copyWith({double? balance}) {
    return Wallet._(
      balancePaise: balance != null ? MoneyUtils.toPaise(balance) : balancePaise,
      initialBalancePaise: initialBalancePaise,
    );
  }

  Wallet deduct(double amount) {
    final amountPaise = MoneyUtils.toPaise(amount);
    return Wallet._(
      balancePaise: balancePaise - amountPaise,
      initialBalancePaise: initialBalancePaise,
    );
  }

  Wallet add(double amount) {
    final amountPaise = MoneyUtils.toPaise(amount);
    return Wallet._(
      balancePaise: balancePaise + amountPaise,
      initialBalancePaise: initialBalancePaise,
    );
  }

  bool hasSufficientBalance(double amount) =>
      balancePaise >= MoneyUtils.toPaise(amount);

  Map<String, dynamic> toJson() => {
        'balancePaise': balancePaise,
        'initialBalancePaise': initialBalancePaise,
        'balance': balance,
        'initialBalance': initialBalance,
      };

  factory Wallet.fromJson(Map<String, dynamic> json) {
    if (json['balancePaise'] != null && json['initialBalancePaise'] != null) {
      return Wallet._(
        balancePaise: (json['balancePaise'] as num).toInt(),
        initialBalancePaise: (json['initialBalancePaise'] as num).toInt(),
      );
    }
    return Wallet(
      balance: (json['balance'] as num).toDouble(),
      initialBalance: (json['initialBalance'] as num).toDouble(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Wallet &&
          runtimeType == other.runtimeType &&
          balancePaise == other.balancePaise &&
          initialBalancePaise == other.initialBalancePaise;

  @override
  int get hashCode => Object.hash(balancePaise, initialBalancePaise);

  @override
  String toString() =>
      'Wallet(balance: ₹${balance.toStringAsFixed(2)}, P&L: ${totalPnl >= 0 ? '+' : ''}₹${totalPnl.toStringAsFixed(2)})';
}
