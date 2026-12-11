# Trading App — Flutter Real-Time Market & Portfolio Simulator

A high-craft, real-time Flutter trading application implementing multi-watchlist management, a single-source-of-truth mock market feed with stress telemetry, a precision Buy/Sell ticket, live portfolio P&L tracking, and persistent order history.

---

## Core Features

### 1. Multi-Watchlist Management
- **Create, rename, duplicate, delete, and drag-reorder watchlists** via the Manage Watchlists bottom sheet.
- **Drag-to-reorder stocks** inside a watchlist (`ReorderableListView.builder`) with preserved per-symbol live price bindings.
- **Add stocks** via a live-updating 10-stock picker (`RELIANCE`, `TCS`, `INFY`, `HDFCBANK`, `ICICIBANK`, `SBIN`, `ITC`, `LT`, `BHARTIARTL`, `AXISBANK`) with search.
- **Swipe-to-remove** (`Dismissible`) with an **Undo** snackbar restoring stocks to their exact original position.
- **Search filter** inside any watchlist (reordering safely paused while filtered).
- **Persistent across restarts** using `SharedPreferences` with schema validation.

### 2. Live Market Feed & Stress Telemetry
- **Single source of truth** (`MarketDataFeed`) broadcasting selective per-tick updates and maintaining a 30-point rolling price history for inline **custom-painted sparklines** (`SparklinePainter`).
- **Intraday High/Low range bars** (`RangeBar`), company/sector metadata, ticker badges, and pill-shaped change indicators (`ChangePillBadge`).
- **Tick-direction flash animations** (`PriceFlash`) that trigger green on up-ticks and red on down-ticks, isolated inside `RepaintBoundary` layers.
- **Compact Market Breadth pill** showing live Advancers vs. Decliners (`adv▲ dec▼`).
- **Search, filter (`All`, `Gainers`, `Losers`), and sort** (`Default`, `Top Gainers`, `Top Losers`, `A-Z`, `Price High-Low`).
- **Configurable tick rate & Stress Telemetry HUD**: `Slow (1s)`, `Normal (500ms)`, `Fast (150ms)`, and `Stress (50ms)` (100+ stock updates/sec) with live `Ticks/s`, `Updates/s`, `UI Frame` FPS readout, and `Pause`/`Resume`.

### 3. Buy/Sell Order Ticket
- **Pre-filled** when tapped from Watchlist, Live Market, Holdings, or Trade Again in Orders—with a symbol dropdown to switch stocks.
- **Strict whole-share validation**: rejects fractional, zero, negative, non-numeric, and oversized (`> 1,000,000`) quantities inline.
- **Live quote hero card**: live LTP, sparkline, intraday range bar, and simulated Bid/Ask spread.
- **Quick quantity chips** (`+1`, `+5`, `+10`, `25%`, `50%`, `MAX` affordable/held).
- **Live impact preview**: Projected Order Value, Balance After Order, Post-Trade Quantity, and Projected Avg Cost.
- **Atomic execution & quote-drift guard**: serialized through `AsyncMutex` (`TradeExecutor`) against the latest feed price at submission time.

### 4. Holdings, Realized P&L & Orders
- **Gradient portfolio hero card**: Current Value, Invested Capital, **Unrealized P&L** (₹ & %), **Realized P&L** (exact cost-basis accounting on sells), and Available Cash.
- **Per-holding allocation %** with progress bars, live P&L, and `PriceFlash` LTP.
- **Dynamic sorting**: `P&L (High to Low)` (default, automatically reorders as prices cross), `Symbol (A-Z)`, and `Current Value (High to Low)`.
- **Orders & Wallet tab**: searchable & filterable (`All`, `Buy`, `Sell`) order history, tap-for-**Trade Receipt** bottom sheet, and **Reset Demo Account** confirmation dialog.
- **Light & Dark themes** (persisted) + **Responsive layout** (`NavigationBar` on mobile `< 800px`, `NavigationRail` on tablet/desktop/web `>= 800px`).

---

## Architecture

```mermaid
flowchart LR
    Feed["MarketDataFeed (Singleton / Isolated)\n30-tick history + telemetry"] -->|"priceStream (changed symbols)"| Prices["PricesNotifier\n(30fps coalesced in stress mode)"]
    Prices -->|"select(symbol)"| Cell["stockPriceProvider(symbol)\nWatchlistTile / StockCard / HoldingTile"]
    Cell -->|"rebuilds only changed symbol"| Flash["RepaintBoundary + PriceFlash"]
    Feed -->|"exact latest quote"| Exec["TradeExecutor + AsyncMutex\n(Buy / Sell / Realized P&L / Reset)"]
    Exec --> State["Wallet / Holdings / Orders / RealizedPnl"]
    State <-->|"JSON + schema validation"| Storage["StorageService (SharedPreferences)"]
```

### Key Engineering Decisions
- **Zero Floating-Point Drift (`MoneyUtils`):** All prices, wallet balances, cost bases (`totalInvestedPaise`), order values, `Stock.change` / `changePercent`, and P&L calculations run in integer **paise** (`100 paise = ₹1.00`), preserving `soldCostPaise + remainingInvestedPaise == totalInvestedPaise` across partial sells and verified over a 1,000-step randomized trade/tick stress test.
- **Fine-Grained Rebuild Isolation:** Screens never watch the entire price map at the root scaffold. Each row subscribes via `stockPriceProvider(symbol)` (`select`), wrapped in `RepaintBoundary` with fixed `itemExtent` list scrolling.
- **Storage Hardening & Recovery:** `StorageService` validates loaded JSON on startup (clamping/filtering corrupt entries, negative balances, unknown symbols, and duplicate IDs) and surfaces non-fatal recovery notices.
- **Lifecycle Awareness:** `WidgetsBindingObserver` pauses the mock timer when backgrounded and resumes cleanly on foreground.

---

## Folder Structure

```text
lib/
├── core/
│   ├── constants/       # 10 stocks, starting prices, metadata, bounds, keys
│   ├── models/          # Stock, Watchlist, Holding, Order, Wallet
│   ├── providers/       # Riverpod notifiers, TradeExecutor, filters, sorting
│   ├── services/        # MarketDataFeed, StorageService
│   └── utils/           # MoneyUtils, InputSanitizer, AsyncMutex, AppHaptics
├── features/
│   ├── watchlist/       # WatchlistScreen, ManageWatchlistsSheet, AddStockDialog, tiles
│   ├── live_prices/     # LivePricesScreen, StockCard, CompactBreadthPill, StressTelemetryPanel
│   ├── buy_sell_ticket/ # BuySellTicketScreen, OrderConfirmationScreen
│   ├── holdings/        # HoldingsScreen, HoldingsSummaryCard, HoldingsSortBar, HoldingTile
│   └── orders/          # OrdersScreen, Trade Receipt sheet, Demo Reset
├── shared/
│   ├── theme/           # AppTheme (Dark & Light Material 3 themes)
│   └── widgets/         # PriceFlash, SparklinePainter, RangeBar, ChangePillBadge
└── main.dart            # App lifecycle observer, responsive NavigationBar/Rail shell
```

---

## Getting Started

### Prerequisites
- Flutter SDK (stable channel, 3.16+ / Dart 3.2+ — tested on **Flutter 3.47.6 / Dart 3.13.5**, pinned in `.flutter-version`)

### Run the App
```bash
git clone https://github.com/nilansh-git/flutter-trading-app.git
cd flutter-trading-app
flutter pub get
flutter run
```

---

## Walkthrough Video

- **Demo Recording (Loom / Screen Recording):** https://drive.google.com/file/d/1J6SsERjHU6GkGqpoU-nozV1g5xBEYWpM/view?usp=sharing

---

## Testing & Verification

The test suite is organized under `test/`:
- `test/unit/` — `MoneyUtils` & 1,000-step drift test, `Watchlist`/`Holding`/`Wallet` models, `MarketDataFeed` telemetry & history, `StorageService` corruption recovery, `InputSanitizer` & `AsyncMutex`.
- `test/providers/` — Multi-watchlist reordering/duplication/persistence, market filters, realized P&L accounting, quote-drift rejection, and dynamic P&L crossover sorting.
- `test/performance/` — **Rebuild-isolation verification** (proving ticking 1 stock rebuilds only that row and skips unheld portfolio math) + 600+ update stress test.
- `test/widgets/` — `PriceFlash` color/direction, `SparklinePainter`, Light/Dark theme persistence, responsive breakpoints, swipe-undo, quick-qty chips, and order receipts.
- `test/integration/` — Full multi-screen user journey including simulated app restart and demo account reset.

Run static analysis and all tests:
```bash
flutter analyze --fatal-infos
flutter test --coverage
```
