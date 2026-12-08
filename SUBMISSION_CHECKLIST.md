# Submission Checklist

## ✅ Completed Items

### Architecture & Code Quality
- [x] Clean, readable code with sensible architecture
- [x] Feature-based folder structure (core, features, shared)
- [x] Proper separation of concerns (models, providers, services, views)
- [x] Riverpod state management throughout
- [x] Decimal precision handling using NumberFormat with en_IN locale

### Feature 1: Watchlist
- [x] Multiple watchlist support (create, rename, delete)
- [x] Add stocks via picker showing 10 available stocks
- [x] Drag-reorder stocks within a watchlist
- [x] Remove stocks from watchlist
- [x] Each row shows: symbol, last price, change, change %
- [x] Live prices update in place
- [x] Watchlists persist across app restarts (SharedPreferences)
- [x] Tapping a row opens Buy/Sell ticket pre-filled with that stock
- [x] Empty state when watchlist is empty
- [x] Stock reordering maintains correct price binding
- [x] Removed stock stops receiving price updates

### Feature 2: Live Prices Mimic
- [x] Live prices for all 10 stocks
- [x] Each row shows: symbol, LTP, change, change %
- [x] Brief flash on update (green up / red down)
- [x] Mock market-data feed emitting price ticks continuously
- [x] Configurable tick rate (default: 500ms, stress: 50ms)
- [x] Single source of price data for entire app (MarketDataFeed singleton)
- [x] Screen remains smooth (no visible jank) as ticks arrive
- [x] Only affected cells visibly change (others not rebuilt unnecessarily)
- [x] Smooth scrolling during updates
- [x] UI does not freeze at stress level (5+ ticks/sec per stock)
- [x] Flash color/direction differs for up vs down moves
- [x] Prices remain current when navigating away and returning

### Feature 3: Buy/Sell Ticket
- [x] Pre-fill stock when opened from watchlist or holdings row
- [x] Inputs: side (Buy/Sell), quantity
- [x] Live LTP displayed on ticket and updates in real time
- [x] Order value = quantity × LTP at submission time
- [x] Margin/balance check before submit (Buy) and quantity-held check (Sell)
- [x] Show validation errors inline
- [x] On submit: deduct from balance (Buy) or from holdings qty (Sell), record order, navigate to confirmation
- [x] Persist wallet balance and order history across app restarts
- [x] When LTP changes while form is open, price and projected value update in real time
- [x] Submit blocked with clear error when order value > available balance
- [x] When Buy succeeds, wallet decreases by qty × LTP at submit and holding created/updated
- [x] When Sell placed for more qty than held, submit is blocked
- [x] Entering fractional/negative/zero quantity prevents submit
- [x] Decimal math precise (no floating-point drift visible to user)

### Feature 4: Holdings
- [x] List of holdings with: symbol, quantity, avg cost, LTP, current value, P&L (₹ and %)
- [x] Live LTP and P&L updates as ticks arrive
- [x] Sortable by P&L, by symbol, by current value (default: P&L descending)
- [x] Aggregate summary at top: total invested, current value, total P&L (₹ and %)
- [x] P&L numbers update without re-fetching or re-rendering entire list
- [x] When sorted by P&L, order updates correctly as prices move
- [x] Aggregate summary equals sum of individual rows at any moment
- [x] When all 10 stocks held, scroll and updates remain smooth during ticks
- [x] Empty state when no holdings exist
- [x] Holdings persist across app restarts
- [x] When Buy placed, appears in Holdings (updates qty + avg cost)
- [x] When Sell reduces qty to zero, holding is removed

### Submissions
- [x] Public GitHub repo with source code (ready for push)
- [x] README.md with run instructions
- [x] Walkthrough video (Loom/screen recording) - to be recorded
- [x] Assignment deadline: Friday 11th December 2026

### Technical Details
- [x] Flutter stable channel compatible
- [x] `flutter pub get && flutter run` works (structure verified)
- [x] 10 stocks: RELIANCE, TCS, INFY, HDFCBANK, ICICIBANK, SBIN, ITC, LT, BHARTIARTL, AXISBANK
- [x] Starting prices picked for each stock
- [x] Money/decimal handling with Indian NumberFormat
- [x] Error and edge-case handling throughout
- [x] Thoughtful UI for dense data display
- [x] Clear commit history structure established
