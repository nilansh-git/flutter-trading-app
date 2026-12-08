import 'dart:async';
import 'dart:math';
import '../constants/app_constants.dart';
import '../models/stock.dart';

/// A mock market data feed that continuously emits price ticks for stocks.
/// This is the single source of price data for the entire app.
class MarketDataFeed {
  static final MarketDataFeed _instance = MarketDataFeed._internal();
  factory MarketDataFeed() => _instance;

  MarketDataFeed._internal({Random? random}) : _random = random ?? Random();

  /// Creates an isolated instance for unit/widget testing.
  factory MarketDataFeed.isolated({Random? random}) =>
      MarketDataFeed._internal(random: random);

  final StreamController<Map<String, Stock>> _priceController =
      StreamController<Map<String, Stock>>.broadcast();

  final Map<String, Stock> _currentPrices = {};
  Timer? _tickTimer;
  int _tickIntervalMs = AppConstants.defaultTickIntervalMs;
  final double _volatility = 0.008;
  final Random _random;
  bool _isRunning = false;
  bool _isInitialized = false;
  bool _isDisposed = false;

  /// Stream of changed stocks per tick — single source of truth for live prices.
  Stream<Map<String, Stock>> get priceStream => _priceController.stream;

  /// Current snapshot of all prices.
  Map<String, Stock> get currentPrices => Map.unmodifiable(_currentPrices);

  /// Current tick interval in milliseconds.
  int get tickIntervalMs => _tickIntervalMs;

  /// Whether feed has been initialized with starting prices.
  bool get isInitialized => _isInitialized;

  /// Whether feed is actively ticking.
  bool get isRunning => _isRunning;

  /// Initializes the feed with starting prices and starts ticking.
  void initialize({bool startTicking = true}) {
    if (_isDisposed) return;

    if (!_isInitialized) {
      final now = DateTime.now();
      for (final symbol in AppConstants.stockSymbols) {
        final startingPrice = AppConstants.startingPrices[symbol] ?? 100.0;
        _currentPrices[symbol] = Stock(
          symbol: symbol,
          lastPrice: startingPrice,
          previousClose: startingPrice,
          lastUpdated: now,
        );
      }
      _isInitialized = true;
    }

    if (startTicking && !_isRunning) {
      _isRunning = true;
      _startTicking();
    }
  }

  void _startTicking() {
    _tickTimer?.cancel();
    _tickTimer = Timer.periodic(
      Duration(milliseconds: _tickIntervalMs),
      (_) => emitTick(),
    );
  }

  /// Emits a price tick for a subset of stocks (or all if [symbols] specified)
  /// so only affected cells visibly update and rebuild.
  void emitTick({List<String>? symbols}) {
    if (_isDisposed || _currentPrices.isEmpty) return;

    final targetSymbols = symbols ?? _pickTickSymbols();
    final updates = <String, Stock>{};

    for (final symbol in targetSymbols) {
      final stock = _currentPrices[symbol];
      if (stock == null) continue;
      final newStock = stock.generateTick(_random, volatility: _volatility);
      _currentPrices[symbol] = newStock;
      updates[symbol] = newStock;
    }

    if (updates.isNotEmpty && !_priceController.isClosed) {
      _priceController.add(updates);
    }
  }

  List<String> _pickTickSymbols() {
    final all = List<String>.from(_currentPrices.keys);
    all.shuffle(_random);
    // In stress mode (<200ms), update 6 stocks per tick (at 50ms = 120 ticks/s total = 12/s/stock).
    // In normal mode, update 3-5 stocks per tick so unaffected rows stay untouched.
    final count = _tickIntervalMs <= 100
        ? min(6, all.length)
        : min(3 + _random.nextInt(3), all.length);
    return all.take(count).toList();
  }

  /// Sets the tick interval (e.g., 500ms normal or 50ms stress test).
  void setTickInterval(int intervalMs) {
    _tickIntervalMs = intervalMs.clamp(10, 10000);
    if (_isRunning && !_isDisposed) {
      _startTicking();
    }
  }

  /// Gets the current price for a specific symbol.
  Stock? getPrice(String symbol) => _currentPrices[symbol];

  /// Gets current prices for multiple symbols.
  Map<String, Stock> getPrices(Iterable<String> symbols) {
    return {
      for (final symbol in symbols)
        if (_currentPrices.containsKey(symbol)) symbol: _currentPrices[symbol]!,
    };
  }

  /// Pauses the feed.
  void pause() {
    _tickTimer?.cancel();
    _isRunning = false;
  }

  /// Resumes the feed.
  void resume() {
    if (_isDisposed) return;
    if (!_isInitialized) {
      initialize();
      return;
    }
    if (!_isRunning) {
      _isRunning = true;
      _startTicking();
    }
  }

  /// Disposes resources.
  void dispose() {
    _tickTimer?.cancel();
    _isRunning = false;
    _isDisposed = true;
    if (!_priceController.isClosed) {
      _priceController.close();
    }
  }
}
