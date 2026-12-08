/// Application constants
class AppConstants {
  /// The 10 stock symbols used throughout the app
  static const List<String> stockSymbols = [
    'RELIANCE',
    'TCS',
    'INFY',
    'HDFCBANK',
    'ICICIBANK',
    'SBIN',
    'ITC',
    'LT',
    'BHARTIARTL',
    'AXISBANK',
  ];

  /// Starting prices for each stock (in INR)
  static const Map<String, double> startingPrices = {
    'RELIANCE': 2450.00,
    'TCS': 3850.00,
    'INFY': 1650.00,
    'HDFCBANK': 1620.00,
    'ICICIBANK': 1080.00,
    'SBIN': 620.00,
    'ITC': 445.00,
    'LT': 3250.00,
    'BHARTIARTL': 1150.00,
    'AXISBANK': 1050.00,
  };

  /// Default tick interval in milliseconds
  static const int defaultTickIntervalMs = 500;

  /// Stress test tick interval (5+ ticks/sec per stock = 50+ ticks/sec overall)
  static const int stressTickIntervalMs = 50;

  /// Initial wallet balance
  static const double initialWalletBalance = 100000.0;

  /// Storage keys
  static const String watchlistsKey = 'watchlists';
  static const String walletBalanceKey = 'wallet_balance';
  static const String orderHistoryKey = 'order_history';
  static const String holdingsKey = 'holdings';
  static const String tickIntervalKey = 'tick_interval_ms';
}
