/// Fixed-point paise utilities to eliminate floating-point drift in money math.
class MoneyUtils {
  MoneyUtils._();

  /// Converts an INR rupee amount to integer paise (nearest paisa).
  /// Throws [ArgumentError] if [amount] is NaN or infinite.
  static int toPaise(double amount) {
    if (!amount.isFinite) {
      throw ArgumentError.value(amount, 'amount', 'Amount must be finite');
    }
    return (amount * 100).round();
  }

  /// Converts integer paise back to INR rupees.
  static double fromPaise(int paise) => paise / 100.0;

  /// Rounds a rupee amount to 2 decimal places.
  static double round2(double amount) => fromPaise(toPaise(amount));

  /// Multiplies a rupee price by an integer quantity using exact paise arithmetic.
  static double multiply(double price, int quantity) =>
      fromPaise(toPaise(price) * quantity);

  /// Adds two rupee amounts using exact paise arithmetic.
  static double add(double a, double b) => fromPaise(toPaise(a) + toPaise(b));

  /// Subtracts [b] from [a] using exact paise arithmetic.
  static double subtract(double a, double b) =>
      fromPaise(toPaise(a) - toPaise(b));
}
