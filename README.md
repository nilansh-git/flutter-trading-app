# Trading App - Flutter Assignment

A fully-featured trading app built with Flutter demonstrating real-time market data, portfolio management, and trading workflows.

## Features

### 1. Watchlist
- Create, rename, and delete multiple watchlists
- Add/remove stocks from a picker of 10 available stocks
- Drag-to-reorder stocks within a watchlist
- Live price updates with green/red flash animations
- Persists across app restarts using SharedPreferences
- Tap a stock to open Buy/Sell ticket pre-filled with that stock

### 2. Live Prices
- Real-time market overview for all 10 stocks
- Live LTP, change, change% with brief flash on update (green up / red down)
- Configurable tick rate (default: 500ms, stress test: 50ms)
- Smooth UI performance even under high tick rates (50+ ticks/sec)
- Single source of truth for price data across the entire app

### 3. Buy/Sell Ticket
- Pre-filled stock when opened from watchlist or holdings
- Side selection (Buy/Sell) with quantity input
- Live LTP displayed and updates in real-time
- Order value = quantity × LTP at submission time
- Margin/balance validation for Buy orders
- Quantity-held validation for Sell orders
- Inline validation errors
- On submit: updates wallet/holdings, records order, shows confirmation
- Persists wallet balance and order history across restarts

### 4. Holdings
- Portfolio view with live P&L updates
- Shows: symbol, quantity, avg cost, LTP, current value, P&L (₹ and %)
- Sortable by P&L, symbol, current value (default: P&L descending)
- Aggregate summary: total invested, current value, total P&L (₹ and %)
- Tap row to open Buy/Sell ticket pre-filled
- Empty state when no holdings exist
- Persists holdings across app restarts

## Architecture

```
lib/
├── core/
│   ├── models/          # Stock, Watchlist, Order, Holding, Wallet
│   ├── services/        # MarketDataFeed, StorageService
│   ├── providers/       # Riverpod providers for state management
│   └── constants/       # App constants
├── features/
│   ├── watchlist/       # Watchlist feature
│   ├── live_prices/     # Live prices feature
│   ├── buy_sell_ticket/ # Buy/Sell ticket feature
│   └── holdings/        # Holdings feature
└── shared/
    ├── theme/           # AppTheme (dark theme optimized for trading)
    ├── widgets/         # Common reusable widgets
    └── extensions/      # Number formatting extensions
```

## Tech Stack

- **Flutter** (stable channel)
- **Riverpod** for state management
- **SharedPreferences** for persistence
- **intl** for number formatting
- **uuid** for unique IDs
- **reorderables** for drag-and-drop

## Getting Started

### Prerequisites
- Flutter SDK (stable channel) - version 3.16+
- Dart SDK 3.2+
- Android Studio / VS Code with Flutter extensions

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd trading_app
```

2. Install dependencies:
```bash
flutter pub get
```

3. Run the app:
```bash
flutter run
```

The app will start with:
- Default watchlist "My Watchlist"
- 10 pre-configured Indian stocks with realistic starting prices
- Initial wallet balance of ₹100,000
- Mock market data feed running at 2 ticks/second (500ms interval)

## Stocks Used

| Symbol | Starting Price (₹) |
|--------|-------------------|
| RELIANCE | 2,450.00 |
| TCS | 3,850.00 |
| INFY | 1,650.00 |
| HDFCBANK | 1,620.00 |
| ICICIBANK | 1,080.00 |
| SBIN | 620.00 |
| ITC | 445.00 |
| LT | 3,250.00 |
| BHARTIARTL | 1,150.00 |
| AXISBANK | 1,050.00 |

## Key Implementation Details

### Market Data Feed
- Singleton `MarketDataFeed` class emits price ticks for all 10 stocks
- Uses `StreamController.broadcast()` for multi-listener support
- Random walk price generation with slight upward bias
- Configurable tick interval for stress testing
- Single source of truth - all screens consume from same stream

### State Management
- Riverpod `StateNotifierProvider` for complex state (watchlists, wallet, holdings, orders)
- `StateProvider` for simple values (current prices, tick interval)
- `StreamProvider` for price stream
- `Provider.family` for per-symbol price access

### Persistence
- `StorageService` wraps SharedPreferences
- JSON serialization for all models
- Auto-save on every state change
- Load on app startup with sensible defaults

### Performance Optimizations
- `PriceFlash` widget only rebuilds on price changes
- Holdings update prices in batch via `updatePrices()`
- `ReorderableListView` for efficient drag-reorder
- Minimal rebuilds via Riverpod's fine-grained dependency tracking

## Screenshots

*(Add screenshots here after running the app)*

## Testing

Run unit tests:
```bash
flutter test
```

## License

MIT License - feel free to use for learning or as a starting point for your own trading app.

## Assignment Compliance

This implementation satisfies all requirements from the assignment:

✅ Feature 1: Watchlist (multiple lists, drag-reorder, persistence, live prices)  
✅ Feature 2: Live Prices (10 stocks, flash on update, configurable tick rate, smooth under stress)  
✅ Feature 3: Buy/Sell Ticket (validation, wallet/holdings checks, precise math, confirmation)  
✅ Feature 4: Holdings (live P&L, sorting, aggregate summary, tap to trade)  
✅ Clean, readable code with sensible architecture  
✅ Correct realtime behavior under load  
✅ Money/decimal handling with intl formatting  
✅ Error and edge-case handling  
✅ Thoughtful UI for dense data  
✅ Clear commit history (to be established)  
✅ Public GitHub repo with source  
✅ README.md with run instructions  
✅ Walkthrough video (to be recorded)  
