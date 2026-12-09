import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/market_data_feed.dart';
import '../../../core/utils/haptics.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/common_widgets.dart';
import '../../../shared/widgets/sparkline.dart';
import '../../buy_sell_ticket/views/buy_sell_ticket_screen.dart';

class LivePricesScreen extends ConsumerStatefulWidget {
  const LivePricesScreen({super.key});

  @override
  ConsumerState<LivePricesScreen> createState() => _LivePricesScreenState();
}

class _LivePricesScreenState extends ConsumerState<LivePricesScreen> {
  bool _showControls = false;
  bool _showSearch = false;
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tickInterval = ref.watch(tickIntervalProvider);
    final isStress = tickInterval <= AppConstants.stressTickIntervalMs;
    final symbolOrder = ref.watch(filteredMarketSymbolsProvider);
    final feed = ref.watch(marketDataFeedProvider);
    final searchQuery = ref.watch(marketSearchQueryProvider);
    final currentFilter = ref.watch(marketFilterProvider);
    final currentSort = ref.watch(marketSortProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const Row(
          children: [
            AppLogoMark(size: 26),
            SizedBox(width: 10),
            Flexible(
              child: Text('Live Market', overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 2),
            child: Center(
              child: LiveFeedStatusDot(
                isRunning: feed.isRunning,
                isStress: isStress,
              ),
            ),
          ),
          IconButton(
            icon: Icon(_showSearch ? Icons.search_off : Icons.search),
            tooltip: 'Search Stocks',
            visualDensity: VisualDensity.compact,
            onPressed: () {
              setState(() {
                _showSearch = !_showSearch;
                if (!_showSearch) {
                  _searchController.clear();
                  ref.read(marketSearchQueryProvider.notifier).state = '';
                }
              });
            },
          ),
          IconButton(
            icon: Icon(_showControls ? Icons.tune : Icons.tune_outlined),
            tooltip: 'Configure Tick Rate & Telemetry',
            visualDensity: VisualDensity.compact,
            onPressed: () => setState(() => _showControls = !_showControls),
          ),
          const ThemeToggleButton(),
        ],
      ),
      body: Column(
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: _showControls
                ? _StressTelemetryPanel(tickInterval: tickInterval)
                : const SizedBox.shrink(),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            child: _showSearch
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                    child: SizedBox(
                      height: 42,
                      child: TextField(
                        controller: _searchController,
                        autofocus: true,
                        style: const TextStyle(fontSize: 13.5),
                        textAlignVertical: TextAlignVertical.center,
                        decoration: InputDecoration(
                          hintText: 'Search stock or sector...',
                          prefixIcon: const Icon(Icons.search, size: 18),
                          prefixIconConstraints: const BoxConstraints(
                            minWidth: 38,
                            maxHeight: 42,
                          ),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          suffixIcon: searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 17),
                                  padding: EdgeInsets.zero,
                                  onPressed: () {
                                    _searchController.clear();
                                    ref
                                        .read(
                                            marketSearchQueryProvider.notifier)
                                        .state = '';
                                  },
                                )
                              : null,
                          suffixIconConstraints: const BoxConstraints(
                            minWidth: 36,
                            maxHeight: 42,
                          ),
                        ),
                        onChanged: (v) {
                          ref.read(marketSearchQueryProvider.notifier).state =
                              v;
                        },
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          // Market Control Strip: Filters + Breadth + Sort
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: theme.scaffoldBackgroundColor,
            child: Row(
              children: [
                // Segmented Filter Pills
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: theme.cardColor,
                          borderRadius: BorderRadius.circular(10),
                          border:
                              Border.all(color: theme.dividerColor, width: 0.7),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: MarketFilter.values.map((filter) {
                            final selected = currentFilter == filter;
                            return InkWell(
                              onTap: () {
                                AppHaptics.selection();
                                ref.read(marketFilterProvider.notifier).state =
                                    filter;
                              },
                              borderRadius: BorderRadius.circular(7),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 11, vertical: 6),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? theme.colorScheme.primary
                                          .withValues(alpha: 0.16)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                child: Text(
                                  filter.label,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: selected
                                        ? theme.colorScheme.primary
                                        : theme.textTheme.bodyMedium?.color,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                const _CompactBreadthPill(),
                const SizedBox(width: 6),
                PopupMenuButton<MarketSort>(
                  tooltip: 'Sort Market',
                  initialValue: currentSort,
                  offset: const Offset(0, 38),
                  elevation: 8,
                  color: theme.cardColor,
                  surfaceTintColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: theme.dividerColor, width: 0.8),
                  ),
                  onSelected: (v) {
                    AppHaptics.selection();
                    ref.read(marketSortProvider.notifier).state = v;
                  },
                  itemBuilder: (context) => MarketSort.values
                      .map((s) => PopupMenuItem(
                            value: s,
                            child: Row(
                              children: [
                                Icon(
                                  s == currentSort
                                      ? Icons.check
                                      : Icons.sort,
                                  size: 16,
                                  color: s == currentSort
                                      ? theme.colorScheme.primary
                                      : theme.hintColor,
                                ),
                                const SizedBox(width: 8),
                                Text(s.label,
                                    style: const TextStyle(fontSize: 13)),
                              ],
                            ),
                          ))
                      .toList(),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      borderRadius: BorderRadius.circular(10),
                      border:
                          Border.all(color: theme.dividerColor, width: 0.7),
                    ),
                    child: Icon(Icons.sort, size: 18, color: theme.hintColor),
                  ),
                ),
              ],
            ),
          ),
          const TradingColumnHeader(
            leftLabel: 'STOCK / RANGE',
            centerLabel: 'TREND',
            rightLabel: 'LTP / CHG',
          ),
          Expanded(
            child: symbolOrder.symbols.isEmpty
                ? const EmptyStateWidget(
                    icon: Icons.filter_list_off,
                    title: 'No Matching Stocks',
                    subtitle: 'Adjust your filter or search query',
                  )
                : ListView.builder(
                    key: const ValueKey('live-prices-list'),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.zero,
                    itemExtent: 86,
                    itemCount: symbolOrder.symbols.length,
                    itemBuilder: (context, index) {
                      final symbol = symbolOrder.symbols[index];
                      return StockCard(
                        key: ValueKey('live-$symbol'),
                        symbol: symbol,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  BuySellTicketScreen(initialSymbol: symbol),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _CompactBreadthPill extends ConsumerWidget {
  const _CompactBreadthPill();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pulse = ref.watch(marketPulseProvider);
    final theme = Theme.of(context);
    final adv = pulse.advancers;
    final dec = pulse.decliners;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.dividerColor, width: 0.7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$adv▲',
            style: const TextStyle(
              color: AppTheme.primaryGreen,
              fontWeight: FontWeight.w700,
              fontSize: 12,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 4),
          Text(
            '$dec▼',
            style: const TextStyle(
              color: AppTheme.primaryRed,
              fontWeight: FontWeight.w700,
              fontSize: 12,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _StressTelemetryPanel extends ConsumerStatefulWidget {
  final int tickInterval;

  const _StressTelemetryPanel({required this.tickInterval});

  @override
  ConsumerState<_StressTelemetryPanel> createState() =>
      _StressTelemetryPanelState();
}

class _StressTelemetryPanelState extends ConsumerState<_StressTelemetryPanel> {
  Timer? _refreshTimer;
  FeedTelemetry _telemetry = const FeedTelemetry(
    ticksPerSecond: 0,
    updatesPerSecond: 0,
    tickIntervalMs: AppConstants.defaultTickIntervalMs,
    isRunning: false,
  );
  double _avgFrameMs = 0;

  @override
  void initState() {
    super.initState();
    _telemetry = ref.read(marketDataFeedProvider).telemetry;
    _refreshTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!mounted) return;
      setState(() {
        _telemetry = ref.read(marketDataFeedProvider).telemetry;
      });
    });
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
  }

  void _onTimings(List<FrameTiming> timings) {
    if (!mounted || timings.isEmpty) return;
    final totalUs = timings.fold<int>(
      0,
      (sum, t) => sum + t.totalSpan.inMicroseconds,
    );
    _avgFrameMs = (totalUs / timings.length) / 1000.0;
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const presets = <(String, int)>[
      ('Slow (1s)', 1000),
      ('Normal (500ms)', AppConstants.defaultTickIntervalMs),
      ('Fast (150ms)', 150),
      ('Stress (50ms)', AppConstants.stressTickIntervalMs),
    ];

    final theme = Theme.of(context);
    final feed = ref.read(marketDataFeedProvider);
    final fpsEstimate =
        _avgFrameMs > 0 ? (1000 / _avgFrameMs).clamp(1, 120).round() : 60;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(bottom: BorderSide(color: theme.dividerColor)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Mock Feed & Stress Telemetry',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    if (feed.isRunning) {
                      feed.pause();
                    } else {
                      feed.resume();
                    }
                    _telemetry = feed.telemetry;
                  });
                },
                icon: Icon(
                  feed.isRunning ? Icons.pause_circle : Icons.play_circle,
                  size: 16,
                ),
                label: Text(feed.isRunning ? 'Pause' : 'Resume'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: presets.map((preset) {
              final isSelected = widget.tickInterval == preset.$2;
              return ChoiceChip(
                label: Text(preset.$1, style: const TextStyle(fontSize: 11.5)),
                selected: isSelected,
                onSelected: (_) {
                  AppHaptics.selection();
                  ref.read(tickIntervalProvider.notifier).state = preset.$2;
                },
                visualDensity: VisualDensity.compact,
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _TelemetryChip(
                label: 'Ticks/s',
                value: '${_telemetry.ticksPerSecond}',
              ),
              const SizedBox(width: 8),
              _TelemetryChip(
                label: 'Updates/s',
                value: '${_telemetry.updatesPerSecond}',
                highlight: _telemetry.updatesPerSecond >= 50,
              ),
              const SizedBox(width: 8),
              _TelemetryChip(
                label: 'UI Frame',
                value: _avgFrameMs > 0
                    ? '$fpsEstimate fps (${_avgFrameMs.toStringAsFixed(1)}ms)'
                    : '60 fps',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TelemetryChip extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _TelemetryChip({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: highlight
              ? AppTheme.accentOrange.withValues(alpha: 0.14)
              : theme.cardColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: highlight ? AppTheme.accentOrange : theme.dividerColor,
            width: 0.7,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.textTheme.labelSmall),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: highlight ? AppTheme.accentOrange : null,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dense, edge-to-edge hairline-divided stock row for Live Market.
class StockCard extends ConsumerWidget {
  final String symbol;
  final VoidCallback? onTap;

  const StockCard({
    super.key,
    required this.symbol,
    this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stock = ref.watch(stockPriceProvider(symbol));
    if (stock == null) {
      return const SizedBox.shrink();
    }
    final history = ref.watch(stockHistoryProvider(symbol));

    final isUp = stock.isUp;
    final priceColor = isUp ? AppTheme.primaryGreen : AppTheme.primaryRed;
    final companyName = AppConstants.stockNames[symbol] ?? symbol;
    final theme = Theme.of(context);

    return RepaintBoundary(
      child: Material(
        color: theme.scaffoldBackgroundColor,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: theme.dividerColor, width: 0.5),
              ),
            ),
            child: Row(
              children: [
                StockBadge(symbol: symbol, isUp: isUp, size: 32),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        symbol,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        companyName,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      RangeBar(
                        low: stock.dayLow,
                        high: stock.dayHigh,
                        current: stock.lastPrice,
                        color: priceColor,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Sparkline(
                  points: history,
                  color: priceColor,
                  width: 48,
                  height: 24,
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      PriceFlash(
                        tickDirection: stock.tickDirection,
                        tickVersion: stock.tickVersion,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 1),
                          child: Text(
                            stock.lastPrice.asCurrency,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      ChangePillBadge(
                        change: stock.change,
                        changePercent: stock.changePercent,
                        compact: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
