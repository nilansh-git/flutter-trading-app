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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Market'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Center(
              child: LiveFeedStatusDot(
                isRunning: feed.isRunning,
                isStress: isStress,
              ),
            ),
          ),
          IconButton(
            icon: Icon(_showControls ? Icons.tune : Icons.tune_outlined),
            tooltip: 'Configure Tick Rate & Telemetry',
            onPressed: () => setState(() => _showControls = !_showControls),
          ),
          const ThemeToggleButton(),
        ],
      ),
      body: Column(
        children: [
          if (_showControls) _StressTelemetryPanel(tickInterval: tickInterval),
          const _MarketPulseBanner(),
          // Search + Sort + Filter strip
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search stock or sector...',
                      prefixIcon: const Icon(Icons.search, size: 19),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 9),
                      suffixIcon: searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                ref
                                    .read(marketSearchQueryProvider.notifier)
                                    .state = '';
                              },
                            )
                          : null,
                    ),
                    onChanged: (v) {
                      ref.read(marketSearchQueryProvider.notifier).state = v;
                    },
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButtonHideUnderline(
                  child: DropdownButton<MarketSort>(
                    value: currentSort,
                    dropdownColor: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(10),
                    icon: const Icon(Icons.sort, size: 19),
                    items: MarketSort.values
                        .map((s) => DropdownMenuItem(
                              value: s,
                              child: Text(s.label,
                                  style: const TextStyle(fontSize: 13)),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        AppHaptics.selection();
                        ref.read(marketSortProvider.notifier).state = v;
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
            child: Row(
              children: MarketFilter.values.map((filter) {
                final selected = currentFilter == filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(filter.label,
                        style: const TextStyle(fontSize: 12)),
                    selected: selected,
                    onSelected: (_) {
                      AppHaptics.selection();
                      ref.read(marketFilterProvider.notifier).state = filter;
                    },
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                );
              }).toList(),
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
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    itemExtent: 100,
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

class _MarketPulseBanner extends ConsumerWidget {
  const _MarketPulseBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pulse = ref.watch(marketPulseProvider);
    final theme = Theme.of(context);
    final adv = pulse.advancers;
    final dec = pulse.decliners;
    final avg = pulse.avgChangePercent;
    final avgColor = avg >= 0 ? AppTheme.primaryGreen : AppTheme.primaryRed;

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 10, 14, 2),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor, width: 0.8),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Market Breadth',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$adv Up',
                      style: const TextStyle(
                        color: AppTheme.primaryGreen,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      ' • ',
                      style: theme.textTheme.bodySmall,
                    ),
                    Text(
                      '$dec Down',
                      style: const TextStyle(
                        color: AppTheme.primaryRed,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Avg ${avg.asPercent}%',
                style: TextStyle(
                  color: avgColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: SizedBox(
              height: 5,
              child: Row(
                children: [
                  if (adv > 0)
                    Expanded(
                      flex: adv,
                      child: Container(color: AppTheme.primaryGreen),
                    ),
                  if (dec > 0)
                    Expanded(
                      flex: dec,
                      child: Container(color: AppTheme.primaryRed),
                    ),
                  if (adv == 0 && dec == 0)
                    Expanded(
                      child: Container(color: theme.dividerColor),
                    ),
                ],
              ),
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
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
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
                  size: 17,
                ),
                label: Text(feed.isRunning ? 'Pause' : 'Resume'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: presets.map((preset) {
              final isSelected = widget.tickInterval == preset.$2;
              return ChoiceChip(
                label: Text(preset.$1, style: const TextStyle(fontSize: 12)),
                selected: isSelected,
                onSelected: (_) {
                  AppHaptics.selection();
                  ref.read(tickIntervalProvider.notifier).state = preset.$2;
                },
                visualDensity: VisualDensity.compact,
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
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
            width: 0.8,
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

    return RepaintBoundary(
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                StockBadge(symbol: symbol, isUp: isUp),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        symbol,
                        style:
                            Theme.of(context).textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        companyName,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 11.5,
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
                  width: 52,
                  height: 26,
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
                              horizontal: 5, vertical: 1),
                          child: Text(
                            stock.lastPrice.asCurrency,
                            style: Theme.of(context)
                                .textTheme
                                .bodyLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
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
