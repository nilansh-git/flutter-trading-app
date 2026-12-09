# Submission Checklist

## Completed Items

### Architecture, Precision & Security
- [x] Feature-based folder structure (`core`, `features`, `shared`)
- [x] Riverpod state management with per-symbol `select` isolation
- [x] Exact integer-paise money arithmetic (`MoneyUtils`) with zero floating-point drift
- [x] `AsyncMutex` serialization and quote-drift re-validation on order execution
- [x] `StorageService` JSON schema validation and corruption recovery
- [x] Input sanitization (`InputSanitizer`) and `AppLifecycleState` pause/resume handling

### Feature 1: Watchlist
- [x] Multiple watchlists: create, rename, duplicate, delete, and drag-reorder watchlists
- [x] Add stocks via searchable 10-stock picker (`AddStockDialog`)
- [x] Drag-to-reorder stocks (`ReorderableListView.builder` with `onReorderItem`)
- [x] Remove via button or swipe-to-remove (`Dismissible`) with Undo snackbar
- [x] Per-watchlist search filter and identical live price binding across watchlists
- [x] Tap row to open Buy/Sell ticket pre-filled with that stock
- [x] Persists across restarts via `SharedPreferences`

### Feature 2: Live Prices Mimic
- [x] Live prices, sparklines, intraday `RangeBar`, and change pills for all 10 stocks
- [x] Green/red tick-direction `PriceFlash` isolated with `RepaintBoundary`
- [x] Configurable tick rate (`1000ms`, `500ms`, `150ms`, `50ms` stress mode) + `Pause`/`Resume`
- [x] Live Stress Telemetry HUD (`Ticks/s`, `Updates/s`, `UI Frame` FPS)
- [x] Market Breadth banner + search, `All`/`Gainers`/`Losers` filters, and sorting

### Feature 3: Buy/Sell Ticket
- [x] Pre-filled symbol (with symbol selector dropdown) and Buy/Sell toggle
- [x] Strict whole-share validation (rejects fractional, zero, negative, oversized inputs)
- [x] Live LTP, sparkline, Bid/Ask spread, projected order value, balance after order, and projected avg cost
- [x] Quick-quantity chips (`+1`, `+5`, `+10`, `25%`, `50%`, `MAX`)
- [x] Updates wallet, holdings, realized P&L, and order history; navigates to confirmation

### Feature 4: Holdings & Orders
- [x] Live portfolio summary (Current Value, Invested, Unrealized P&L, Realized P&L, Available Cash)
- [x] Dynamic sorting (`P&L` descending default, `Symbol`, `Current Value`)
- [x] Per-holding portfolio weight % allocation bar and tap-to-trade
- [x] Filterable/searchable Order History, tap-for-Trade-Receipt sheet, and Reset Demo Account

### Testing, CI & Deliverables
- [x] Unit, provider, performance/rebuild-isolation, widget, and end-to-end integration tests
- [x] GitHub Actions CI workflow (`.github/workflows/ci.yml`)
- [x] Public GitHub repository with clean conventional commit history
- [x] Updated `README.md` with architecture diagram and run instructions
- [ ] Walkthrough video (Loom / screen recording) to attach on submission
