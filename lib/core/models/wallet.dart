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
    final bal = MoneyUtils.toPaise(balance);
    final initBal = MoneyUtils.toPaise(initialBalance);
    if (bal < 0) {
      throw ArgumentError.value(balance, 'balance', 'Balance cannot be negative');
    }
    if (initBal <= 0) {
      throw ArgumentError.value(
          initialBalance, 'initialBalance', 'Initial balance must be positive');
    }
    return Wallet._(
      balancePaise: bal,
      initialBalancePaise: initBal,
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
    final nextPaise =
        balance != null ? MoneyUtils.toPaise(balance) : balancePaise;
    if (nextPaise < 0) {
      throw ArgumentError.value(balance, 'balance', 'Balance cannot be negative');
    }
    return Wallet._(
      balancePaise: nextPaise,
      initialBalancePaise: initialBalancePaise,
    );
  }

  Wallet deduct(double amount) {
    final amountPaise = MoneyUtils.toPaise(amount);
    if (amountPaise <= 0) {
      throw ArgumentError.value(
          amount, 'amount', 'Deduction amount must be positive');
    }
    if (amountPaise > balancePaise) {
      throw StateError('Insufficient wallet balance');
    }
    return Wallet._(
      balancePaise: balancePaise - amountPaise,
      initialBalancePaise: initialBalancePaise,
    );
  }

  Wallet add(double amount) {
    final amountPaise = MoneyUtils.toPaise(amount);
    if (amountPaise <= 0) {
      throw ArgumentError.value(
          amount, 'amount', 'Credit amount must be positive');
    }
    return Wallet._(
      balancePaise: balancePaise + amountPaise,
      initialBalancePaise: initialBalancePaise,
    );
  }

  bool hasSufficientBalance(double amount) {
    final amountPaise = MoneyUtils.toPaise(amount);
    return amountPaise > 0 && balancePaise >= amountPaise;
  }

  Map<String, dynamic> toJson() => {
        'balancePaise': balancePaise,
        'initialBalancePaise': initialBalancePaise,
        'balance': balance,
        'initialBalance': initialBalance,
      };

  factory Wallet.fromJson(Map<String, dynamic> json) {
    if (json['balancePaise'] != null && json['initialBalancePaise'] != null) {
      final bal = (json['balancePaise'] as num).toInt();
      final initBal = (json['initialBalancePaise'] as num).toInt();
      if (bal < 0 || initBal <= 0) {
        throw const FormatException('Invalid negative or zero wallet balance');
      }
      return Wallet._(
        balancePaise: bal,
        initialBalancePaise: initBal,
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
