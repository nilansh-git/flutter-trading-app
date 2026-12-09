import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/providers/app_providers.dart';
import 'package:trading_app/core/services/market_data_feed.dart';
import 'package:trading_app/core/services/storage_service.dart';
import 'package:trading_app/features/buy_sell_ticket/views/buy_sell_ticket_screen.dart';
import 'package:trading_app/features/holdings/widgets/holding_tile.dart';
import 'package:trading_app/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 5 Buy/Sell Ticket, Holdings & Orders Widget Tests', () {
    late StorageService storage;
    late MarketDataFeed feed;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      storage = StorageService();
      await storage.init();
      feed = MarketDataFeed.isolated(random: Random(64));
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
        'Buy/Sell Ticket quick-qty chips, Balance After Order, Projected Avg Cost & Order Receipt flow',
        (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      // Go to Orders tab and open a new Buy/Sell ticket
      await tester.tap(find.text('Orders'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Place Order'));
      await tester.pumpAndSettle();

      // Verify Bid/Ask strip and quick-qty chips exist
      expect(find.textContaining('Bid ₹'), findsOneWidget);
      expect(find.text('+5'), findsOneWidget);

      // Tap +5 chip -> RELIANCE 5 * 2450 = 12,250 -> Balance After Order = 87,750
      await tester.tap(find.text('+5'));
      await tester.pump();

      expect(find.text('Balance After Order'), findsOneWidget);
      expect(find.text('₹87,750.00'), findsOneWidget);
      expect(find.text('Projected Avg Cost'), findsOneWidget);

      // Place buy order
      await tester.tap(find.text('Place Buy Order'));
      await tester.pumpAndSettle();
      expect(find.text('Order Executed'), findsOneWidget);
      expect(find.text('BUY 5 RELIANCE'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      // Verify order appears in Orders tab and tap it for Trade Receipt modal
      expect(find.text('RELIANCE • 5 shares'), findsOneWidget);
      await tester.tap(find.text('RELIANCE • 5 shares'));
      await tester.pumpAndSettle();
      expect(find.text('FILLED'), findsOneWidget);
      expect(find.text('Trade RELIANCE Again'), findsOneWidget);

      // Close modal via Trade Again -> opens pre-filled ticket
      await tester.tap(find.text('Trade RELIANCE Again'));
      await tester.pumpAndSettle();
      expect(find.byType(BuySellTicketScreen), findsOneWidget);
      expect(find.text('RELIANCE Ticket'), findsOneWidget);
      Navigator.pop(tester.element(find.byType(BuySellTicketScreen)));
      await tester.pumpAndSettle();

      // Verify Holdings tab shows weight %, Unrealized P&L, Realized P&L, and sort dropdown
      await tester.tap(find.text('Holdings'));
      await tester.pumpAndSettle();
      expect(find.text('Portfolio Current Value'), findsOneWidget);
      expect(find.text('Unrealized P&L'), findsOneWidget);
      expect(find.text('Realized P&L'), findsOneWidget);
      expect(find.byType(HoldingTile), findsOneWidget);
      expect(find.text('100.0%'), findsOneWidget);

      // Go back to Orders tab, filter Sell (empty), then Reset Demo Account
      await tester.tap(find.text('Orders'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Sell'));
      await tester.pumpAndSettle();
      expect(find.text('No Matching Orders'), findsOneWidget);

      await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
      await tester.pumpAndSettle();
      expect(find.text('RELIANCE • 5 shares'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.restart_alt));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset Account'));
      await tester.pumpAndSettle();
      expect(find.text('No Orders Yet'), findsOneWidget);
      expect(find.text('₹1,00,000.00'), findsOneWidget);
    });
  });
}
