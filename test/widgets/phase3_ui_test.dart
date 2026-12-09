import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/providers/app_providers.dart';
import 'package:trading_app/core/services/market_data_feed.dart';
import 'package:trading_app/core/services/storage_service.dart';
import 'package:trading_app/main.dart';
import 'package:trading_app/shared/theme/app_theme.dart';
import 'package:trading_app/shared/widgets/common_widgets.dart';
import 'package:trading_app/shared/widgets/sparkline.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 3 UI & UX', () {
    late StorageService storage;
    late MarketDataFeed feed;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      storage = StorageService();
      await storage.init();
      feed = MarketDataFeed.isolated(random: Random(55));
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

    testWidgets('PriceFlash animates green on up tick and red on down tick',
        (tester) async {
      Color? flashColor() {
        final box = tester.widget<DecoratedBox>(
          find.descendant(
            of: find.byType(PriceFlash),
            matching: find.byType(DecoratedBox),
          ),
        );
        return (box.decoration as BoxDecoration).color;
      }

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PriceFlash(
              tickDirection: 0,
              tickVersion: 0,
              child: Text('₹2,450.00'),
            ),
          ),
        ),
      );
      expect(flashColor(), Colors.transparent);

      // Tick UP
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PriceFlash(
              tickDirection: 1,
              tickVersion: 1,
              child: Text('₹2,455.00'),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      final upColor = flashColor()!;
      expect(upColor.a, greaterThan(0));
      expect(upColor.g, greaterThan(upColor.r));

      await tester.pumpAndSettle();
      expect(flashColor(), Colors.transparent);

      // Tick DOWN
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PriceFlash(
              tickDirection: -1,
              tickVersion: 2,
              child: Text('₹2,448.00'),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      final downColor = flashColor()!;
      expect(downColor.a, greaterThan(0));
      expect(downColor.r, greaterThan(downColor.g));

      await tester.pumpAndSettle();

      // Same tickVersion must NOT flash
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PriceFlash(
              tickDirection: -1,
              tickVersion: 2,
              child: Text('₹2,448.00'),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      expect(flashColor(), Colors.transparent);
    });

    testWidgets('Sparkline handles empty, single, flat, and trending series',
        (tester) async {
      for (final series in const <List<double>>[
        [],
        [100.0],
        [100.0, 100.0, 100.0],
        [100.0, 104.5, 98.0, 112.25],
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Sparkline(
                points: series,
                color: AppTheme.primaryGreen,
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
      }

      final p1 = SparklinePainter(
        points: const [100, 102],
        color: AppTheme.primaryGreen,
      );
      final p2 = SparklinePainter(
        points: const [100, 102],
        color: AppTheme.primaryGreen,
      );
      final p3 = SparklinePainter(
        points: const [100, 103],
        color: AppTheme.primaryGreen,
      );
      expect(p1.shouldRepaint(p2), isFalse);
      expect(p1.shouldRepaint(p3), isTrue);
    });

    testWidgets('Theme toggle switches Dark <-> Light and persists',
        (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
          ThemeMode.dark);

      await tester.tap(find.byIcon(Icons.light_mode_outlined).first);
      await tester.pumpAndSettle();

      expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
          ThemeMode.light);
      expect(storage.loadThemeModeSync(), 'light');

      // Simulate restart with same StorageService
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
          ThemeMode.light);
    });

    testWidgets(
        'Responsive shell renders NavigationBar on mobile and NavigationRail on wide screens',
        (tester) async {
      // Mobile viewport (390x844)
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);

      // Wide desktop/tablet viewport (1200x800)
      tester.view.physicalSize = const Size(1200, 800);
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });
  });
}
