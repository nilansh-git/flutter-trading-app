import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/providers/app_providers.dart';
import 'package:trading_app/core/services/market_data_feed.dart';
import 'package:trading_app/core/services/storage_service.dart';
import 'package:trading_app/features/live_prices/views/live_prices_screen.dart';
import 'package:trading_app/features/watchlist/widgets/watchlist_tile.dart';
import 'package:trading_app/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 4 Watchlist & Live Market Widget Tests', () {
    late StorageService storage;
    late MarketDataFeed feed;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      storage = StorageService();
      await storage.init();
      feed = MarketDataFeed.isolated(random: Random(88));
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

    testWidgets(
        'Watchlist Manage sheet, stock filter, and swipe-to-remove with Undo work',
        (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      // Add RELIANCE and TCS to default watchlist
      await tester.tap(find.text('Add Stocks'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('RELIANCE'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('TCS'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(find.text('RELIANCE'), findsOneWidget);
      expect(find.text('TCS'), findsOneWidget);

      // Filter inside watchlist
      await tester.enterText(
          find.widgetWithText(TextField, 'Filter My Watchlist...'), 'TCS');
      await tester.pumpAndSettle();
      expect(
        find.descendant(
            of: find.byType(WatchlistTile), matching: find.text('TCS')),
        findsOneWidget,
      );
      expect(
        find.descendant(
            of: find.byType(WatchlistTile), matching: find.text('RELIANCE')),
        findsNothing,
      );
      expect(find.text('Clear filter to drag-reorder stocks'), findsOneWidget);

      // Clear filter
      await tester.tap(find.byIcon(Icons.clear));
      await tester.pumpAndSettle();
      expect(find.text('RELIANCE'), findsOneWidget);

      // Swipe RELIANCE to remove, then tap UNDO
      await tester.drag(find.text('RELIANCE'), const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(find.text('RELIANCE'), findsNothing);
      expect(find.text('UNDO'), findsOneWidget);

      await tester.tap(find.text('UNDO'));
      await tester.pumpAndSettle();
      expect(find.text('RELIANCE'), findsOneWidget);

      // Open Manage Watchlists bottom sheet and duplicate watchlist
      await tester.tap(find.byIcon(Icons.reorder));
      await tester.pumpAndSettle();
      expect(find.text('Manage Watchlists'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.copy_outlined).first);
      await tester.pumpAndSettle();
      expect(find.text('My Watchlist Copy'), findsAtLeastNWidgets(1));
    });

    testWidgets(
        'Live Market displays Breadth pill, Telemetry HUD, and search filter',
        (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Live Prices'));
      await tester.pumpAndSettle();

      expect(find.text('10▲'), findsOneWidget);
      expect(find.text('0▼'), findsOneWidget);
      expect(find.text('LIVE'), findsNothing); // paused because startTicking=false
      expect(find.text('PAUSED'), findsOneWidget);

      // Open Stress Telemetry HUD
      await tester.tap(find.byIcon(Icons.tune_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Mock Feed & Stress Telemetry'), findsOneWidget);
      expect(find.text('Ticks/s'), findsOneWidget);
      expect(find.text('Updates/s'), findsOneWidget);
      expect(find.text('UI Frame'), findsOneWidget);

      // Open collapsible search bar and search for Infosys
      await tester.tap(find.byIcon(Icons.search));
      await tester.pumpAndSettle();
      await tester.enterText(
          find.widgetWithText(TextField, 'Search stock or sector...'), 'INFY');
      await tester.pumpAndSettle();
      expect(
        find.descendant(
            of: find.byType(StockCard), matching: find.text('INFY')),
        findsOneWidget,
      );
      expect(
        find.descendant(
            of: find.byType(StockCard), matching: find.text('RELIANCE')),
        findsNothing,
      );
    });
  });
}
