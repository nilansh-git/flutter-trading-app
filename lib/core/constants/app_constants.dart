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

  static final Set<String> validSymbolSet = Set<String>.unmodifiable(stockSymbols);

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

  /// Display company names for dense trading rows
  static const Map<String, String> stockNames = {
    'RELIANCE': 'Reliance Industries',
    'TCS': 'Tata Consultancy',
    'INFY': 'Infosys Ltd',
    'HDFCBANK': 'HDFC Bank',
    'ICICIBANK': 'ICICI Bank',
    'SBIN': 'State Bank of India',
    'ITC': 'ITC Limited',
    'LT': 'Larsen & Toubro',
    'BHARTIARTL': 'Bharti Airtel',
    'AXISBANK': 'Axis Bank',
  };

  /// Sector tags per stock
  static const Map<String, String> stockSectors = {
    'RELIANCE': 'Energy',
    'TCS': 'IT Services',
    'INFY': 'IT Services',
    'HDFCBANK': 'Banking',
    'ICICIBANK': 'Banking',
    'SBIN': 'Banking',
    'ITC': 'FMCG',
    'LT': 'Infra',
    'BHARTIARTL': 'Telecom',
    'AXISBANK': 'Banking',
  };

  /// Default tick interval in milliseconds
  static const int defaultTickIntervalMs = 500;

  /// Stress test tick interval (5+ ticks/sec per stock = 50+ ticks/sec overall)
  static const int stressTickIntervalMs = 50;

  /// Coalesce rapid UI updates when feed interval is at or below this threshold
  static const int coalesceThresholdMs = 60;

  /// Batch interval (~30fps) for coalescing rapid stress-mode bursts
  static const int coalesceIntervalMs = 33;

  /// Rolling history length kept per stock for sparklines
  static const int priceHistoryCapacity = 30;

  /// Initial wallet balance
  static const double initialWalletBalance = 100000.0;

  /// Upper bound on shares per single order to prevent integer overflow/layout abuse
  static const int maxOrderQuantity = 1000000;

  /// Storage keys
  static const String watchlistsKey = 'watchlists';
  static const String walletBalanceKey = 'wallet_balance';
  static const String orderHistoryKey = 'order_history';
  static const String holdingsKey = 'holdings';
  static const String tickIntervalKey = 'tick_interval_ms';
  static const String themeModeKey = 'theme_mode';
  static const String realizedPnlKey = 'realized_pnl_paise';
}
