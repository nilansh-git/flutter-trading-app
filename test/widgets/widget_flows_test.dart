import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/constants/app_constants.dart';
import 'package:trading_app/core/providers/app_providers.dart';
import 'package:trading_app/core/services/market_data_feed.dart';
import 'package:trading_app/core/services/storage_service.dart';
import 'package:trading_app/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StorageService storage;
  late MarketDataFeed feed;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = StorageService();
    await storage.init();
    feed = MarketDataFeed.isolated(random: Random(123));
    feed.initialize(startTicking: false);
  });

  tearDown(() {
    feed.dispose();
  });

  Widget buildApp() {
    return ProviderScope(
      overrides: [
        storageServiceProvider.overrideWithValue(storage),
        marketDataFeedProvider.overrideWithValue(feed),
      ],
      child: const TradingApp(),
    );
  }

  testWidgets('end-to-end watchlist add, buy/sell validation, order & holdings',
      (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    // Watchlist starts empty
    expect(find.text('Watchlist is Empty'), findsOneWidget);

    // Open Add Stock dialog, search for ITC, and add it
    await tester.tap(find.text('Add Stocks'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'ITC');
    await tester.pumpAndSettle();

    expect(find.text('ITC'), findsNWidgets(2)); // search text + list tile
    await tester.tap(find.byIcon(Icons.add_circle));
    await tester.pumpAndSettle();

    // ITC disappears from picker list once added
    expect(find.byIcon(Icons.add_circle), findsNothing);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    // Tap ITC row to open pre-filled Buy/Sell Ticket
    await tester.tap(find.text('ITC'));
    await tester.pumpAndSettle();
    expect(find.text('ITC Ticket'), findsOneWidget);

    // Fractional quantity validation blocks submit
    await tester.enterText(find.byType(TextFormField), '1.5');
    await tester.pump();
    expect(find.text('Fractional quantities are not allowed'), findsOneWidget);

    // Zero quantity validation blocks submit
    await tester.enterText(find.byType(TextFormField), '0');
    await tester.pump();
    expect(
        find.text('Quantity must be a positive whole number'), findsOneWidget);

    // Insufficient balance validation blocks submit (1000 * 445 = 445,000 > 100,000)
    await tester.enterText(find.byType(TextFormField), '1000');
    await tester.pump();
    expect(find.textContaining('Insufficient balance'), findsOneWidget);

    // Valid buy: 2 shares of ITC @ 445.00
    await tester.enterText(find.byType(TextFormField), '2');
    await tester.pump();
    await tester.tap(find.text('Place Buy Order'));
    await tester.pumpAndSettle();

    // Confirmation screen shown
    expect(find.text('Order Executed'), findsOneWidget);
    expect(find.text('BUY 2 ITC'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    // Navigate to Holdings tab
    await tester.tap(find.text('Holdings'));
    await tester.pumpAndSettle();

    expect(find.text('ITC'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Qty: 2'), findsOneWidget);

    // Tap holding row -> opens Buy/Sell Ticket without crashing
    await tester.tap(find.textContaining('Qty: 2'));
    await tester.pumpAndSettle();
    expect(find.text('ITC Ticket'), findsOneWidget);

    // Switch to SELL and test oversell block
    await tester.tap(find.text('SELL'));
    await tester.pump();
    await tester.enterText(find.byType(TextFormField), '5');
    await tester.pump();
    expect(find.text('Cannot sell 5 shares (held: 2)'), findsOneWidget);

    // Sell all 2 shares -> holding removed, wallet restored
    await tester.tap(find.text('MAX'));
    await tester.pump();
    await tester.tap(find.text('Place Sell Order'));
    await tester.pumpAndSettle();

    expect(find.text('SELL 2 ITC'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.text('No Holdings'), findsOneWidget);
  });

  testWidgets('Live Prices displays all 10 stocks and handles rapid ticks',
      (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Live Prices'));
    await tester.pumpAndSettle();

    // First few stocks are visible, scroll to verify remaining stocks render smoothly
    expect(find.text('RELIANCE'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text(AppConstants.stockSymbols.last),
      200,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('live-prices-list')),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('AXISBANK'), findsOneWidget);

    // Emit multiple ticks and pump frames (including flash animations)
    for (var i = 0; i < 10; i++) {
      feed.emitTick();
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  });
}
