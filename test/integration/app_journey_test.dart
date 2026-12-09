import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/providers/app_providers.dart';
import 'package:trading_app/core/services/market_data_feed.dart';
import 'package:trading_app/core/services/storage_service.dart';
import 'package:trading_app/features/holdings/widgets/holding_tile.dart';
import 'package:trading_app/features/watchlist/widgets/watchlist_tile.dart';
import 'package:trading_app/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
      'full end-to-end app journey across watchlist, live market, trading, holdings, orders, restart, and reset',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final storage = StorageService();
    await storage.init();

    final feed1 = MarketDataFeed.isolated(random: Random(77));
    feed1.initialize(startTicking: false);

    Widget buildApp(MarketDataFeed feed) {
      return ProviderScope(
        key: ValueKey(identityHashCode(feed)),
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          marketDataFeedProvider.overrideWithValue(feed),
        ],
        child: const TradingApp(),
      );
    }

    await tester.pumpWidget(buildApp(feed1));
    await tester.pumpAndSettle();

    // 1. Create a second watchlist "Growth" and add RELIANCE + ITC
    await tester.tap(find.byTooltip('Create Watchlist'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      ),
      'Growth',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Stocks'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('RELIANCE'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'ITC',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_circle));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
          of: find.byType(WatchlistTile), matching: find.text('RELIANCE')),
      findsOneWidget,
    );
    expect(
      find.descendant(
          of: find.byType(WatchlistTile), matching: find.text('ITC')),
      findsOneWidget,
    );

    // 2. Tap RELIANCE -> Buy 2 shares
    await tester.tap(
      find.descendant(
          of: find.byType(WatchlistTile), matching: find.text('RELIANCE')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '2');
    await tester.pump();
    await tester.tap(find.text('Place Buy Order'));
    await tester.pumpAndSettle();
    expect(find.text('BUY 2 RELIANCE'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    // 3. Navigate to Live Prices, enable Stress (50ms), emit ticks
    await tester.tap(find.text('Live Prices'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.tune_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stress (50ms)'));
    await tester.pump();

    for (var i = 0; i < 8; i++) {
      feed1.emitTick();
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pumpAndSettle();

    // 4. Buy 4 ITC, then partial sell 2 ITC so Realized P&L is recorded
    await tester.tap(find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Watchlist'),
    ));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
          of: find.byType(WatchlistTile), matching: find.text('ITC')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '4');
    await tester.pump();
    await tester.tap(find.text('Place Buy Order'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    // Go to Holdings -> tap ITC -> sell 2 shares
    await tester.tap(find.text('Holdings'));
    await tester.pumpAndSettle();
    expect(find.byType(HoldingTile), findsNWidgets(2));

    await tester.tap(
      find.descendant(
          of: find.byType(HoldingTile), matching: find.text('ITC')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('SELL'));
    await tester.pump();
    await tester.enterText(find.byType(TextFormField), '2');
    await tester.pump();
    await tester.tap(find.text('Place Sell Order'));
    await tester.pumpAndSettle();
    expect(find.text('SELL 2 ITC'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    // 5. Verify Orders screen has 3 orders and receipt opens cleanly
    await tester.tap(find.text('Orders'));
    await tester.pumpAndSettle();
    expect(find.text('3'), findsOneWidget);

    await tester.tap(find.text('ITC • 2 shares'));
    await tester.pumpAndSettle();
    expect(find.text('FILLED'), findsOneWidget);
    Navigator.pop(tester.element(find.text('FILLED')));
    await tester.pumpAndSettle();

    // 6. Simulate full app restart with a fresh ProviderScope & feed
    feed1.dispose();
    final feed2 = MarketDataFeed.isolated(random: Random(78));
    feed2.initialize(startTicking: false);

    await tester.pumpWidget(buildApp(feed2));
    await tester.pumpAndSettle();

    // Restored watchlist "Growth" still present
    expect(find.text('Growth'), findsOneWidget);

    // Restored holdings still present
    await tester.tap(find.text('Holdings'));
    await tester.pumpAndSettle();
    expect(find.byType(HoldingTile), findsNWidgets(2));

    // Restored 3 orders still present, then reset demo account
    await tester.tap(find.text('Orders'));
    await tester.pumpAndSettle();
    expect(find.text('3'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.restart_alt));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset Account'));
    await tester.pumpAndSettle();

    expect(find.text('No Orders Yet'), findsOneWidget);
    expect(find.text('₹1,00,000.00'), findsOneWidget);

    feed2.dispose();
  });
}
