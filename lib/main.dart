import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/providers/app_providers.dart';
import 'core/services/market_data_feed.dart';
import 'core/services/storage_service.dart';
import 'core/utils/haptics.dart';
import 'features/holdings/views/holdings_screen.dart';
import 'features/live_prices/views/live_prices_screen.dart';
import 'features/orders/views/orders_screen.dart';
import 'features/watchlist/views/watchlist_screen.dart';
import 'shared/theme/app_theme.dart';
import 'shared/widgets/common_widgets.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final storage = StorageService();
  await storage.init();

  final feed = MarketDataFeed();
  feed.initialize();

  runApp(
    ProviderScope(
      overrides: [
        storageServiceProvider.overrideWithValue(storage),
        marketDataFeedProvider.overrideWithValue(feed),
      ],
      child: const TradingApp(),
    ),
  );
}

class TradingApp extends ConsumerStatefulWidget {
  const TradingApp({super.key});

  @override
  ConsumerState<TradingApp> createState() => _TradingAppState();
}

class _TradingAppState extends ConsumerState<TradingApp>
    with WidgetsBindingObserver {
  bool _wasRunningBeforePause = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final feed = ref.read(marketDataFeedProvider);
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _wasRunningBeforePause = feed.isRunning;
      if (feed.isRunning) {
        feed.pause();
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_wasRunningBeforePause) {
        feed.resume();
        _wasRunningBeforePause = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Keep market feed tick interval synchronized with provider setting.
    ref.listen<int>(tickIntervalProvider, (previous, next) {
      ref.read(marketDataFeedProvider).setTickInterval(next);
    });

    // Keep currentPricesProvider active across the entire app lifecycle.
    ref.listen(currentPricesProvider, (_, __) {});

    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'Trading App',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      builder: (context, child) {
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: child,
        );
      },
      home: const MainNavigationScreen(),
    );
  }
}

class MainNavigationScreen extends ConsumerStatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  ConsumerState<MainNavigationScreen> createState() =>
      _MainNavigationScreenState();
}

class _MainNavigationScreenState extends ConsumerState<MainNavigationScreen>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  late final AnimationController _tabFadeController;
  late final Animation<double> _tabFadeAnimation;

  static const List<Widget> _screens = [
    WatchlistScreen(),
    LivePricesScreen(),
    HoldingsScreen(),
    OrdersScreen(),
  ];

  static const List<NavigationDestination> _destinations = [
    NavigationDestination(
      icon: Icon(Icons.star_border),
      selectedIcon: Icon(Icons.star),
      label: 'Watchlist',
    ),
    NavigationDestination(
      icon: Icon(Icons.show_chart_outlined),
      selectedIcon: Icon(Icons.show_chart),
      label: 'Live Prices',
    ),
    NavigationDestination(
      icon: Icon(Icons.account_balance_wallet_outlined),
      selectedIcon: Icon(Icons.account_balance_wallet),
      label: 'Holdings',
    ),
    NavigationDestination(
      icon: Icon(Icons.receipt_long_outlined),
      selectedIcon: Icon(Icons.receipt_long),
      label: 'Orders',
    ),
  ];

  static const List<NavigationRailDestination> _railDestinations = [
    NavigationRailDestination(
      icon: Icon(Icons.star_border),
      selectedIcon: Icon(Icons.star),
      label: Text('Watchlist'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.show_chart_outlined),
      selectedIcon: Icon(Icons.show_chart),
      label: Text('Live Prices'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.account_balance_wallet_outlined),
      selectedIcon: Icon(Icons.account_balance_wallet),
      label: Text('Holdings'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.receipt_long_outlined),
      selectedIcon: Icon(Icons.receipt_long),
      label: Text('Orders'),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabFadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      value: 1.0,
    );
    _tabFadeAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _tabFadeController, curve: Curves.easeOutCubic),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final storage = ref.read(storageServiceProvider);
      if (storage.hasRecoveryWarnings) {
        final msg = storage.recoveryWarnings.first;
        storage.clearRecoveryWarnings();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _tabFadeController.dispose();
    super.dispose();
  }

  void _onSelectIndex(int index) {
    if (_selectedIndex == index) return;
    AppHaptics.selection();
    _tabFadeController.forward(from: 0.0);
    setState(() => _selectedIndex = index);
  }

  Widget _buildTabStack() {
    return FadeTransition(
      opacity: _tabFadeAnimation,
      child: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 800;
        final isExtended = constraints.maxWidth >= 1100;

        if (isWide) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _onSelectIndex,
                  extended: isExtended,
                  labelType: isExtended
                      ? NavigationRailLabelType.none
                      : NavigationRailLabelType.all,
                  leading: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: AppLogoMark(size: 32),
                  ),
                  trailing: const Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 16),
                        child: ThemeToggleButton(),
                      ),
                    ),
                  ),
                  destinations: _railDestinations,
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: _buildTabStack(),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          body: _buildTabStack(),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: Theme.of(context).dividerColor,
                  width: 0.6,
                ),
              ),
            ),
            child: NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: _onSelectIndex,
              destinations: _destinations,
              height: 66,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            ),
          ),
        );
      },
    );
  }
}
