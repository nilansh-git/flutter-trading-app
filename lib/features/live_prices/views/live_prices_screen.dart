import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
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

  @override
  Widget build(BuildContext context) {
    final tickInterval = ref.watch(tickIntervalProvider);
    final isStress = tickInterval <= AppConstants.stressTickIntervalMs;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Prices'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: (isStress ? AppTheme.accentOrange : AppTheme.primaryGreen)
                      .withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isStress ? 'STRESS ${tickInterval}ms' : '${tickInterval}ms',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color:
                        isStress ? AppTheme.accentOrange : AppTheme.primaryGreen,
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            icon: Icon(_showControls ? Icons.tune : Icons.tune_outlined),
            tooltip: 'Configure Tick Rate',
            onPressed: () => setState(() => _showControls = !_showControls),
          ),
          const ThemeToggleButton(),
        ],
      ),
      body: Column(
        children: [
          if (_showControls) _TickRateControlBar(tickInterval: tickInterval),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemExtent: 92,
              itemCount: AppConstants.stockSymbols.length,
              itemBuilder: (context, index) {
                final symbol = AppConstants.stockSymbols[index];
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

class _TickRateControlBar extends ConsumerWidget {
  final int tickInterval;

  const _TickRateControlBar({required this.tickInterval});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const presets = <(String, int)>[
      ('Slow (1s)', 1000),
      ('Normal (500ms)', AppConstants.defaultTickIntervalMs),
      ('Fast (150ms)', 150),
      ('Stress (50ms)', AppConstants.stressTickIntervalMs),
    ];

    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(bottom: BorderSide(color: theme.dividerColor)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mock Feed Tick Rate',
            style: Theme.of(context).textTheme.labelMedium,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: presets.map((preset) {
              final isSelected = tickInterval == preset.$2;
              return ChoiceChip(
                label: Text(preset.$1),
                selected: isSelected,
                onSelected: (_) {
                  ref.read(tickIntervalProvider.notifier).state = preset.$2;
                },
              );
            }).toList(),
          ),
        ],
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

    return RepaintBoundary(
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      symbol,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Prev Close: ${stock.previousClose.asCurrency}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Sparkline(
                points: history,
                color: priceColor,
                width: 56,
                height: 26,
              ),
              const SizedBox(width: 10),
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
                            horizontal: 6, vertical: 2),
                        child: Text(
                          stock.lastPrice.asCurrency,
                          style: Theme.of(context)
                              .textTheme
                              .bodyLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${stock.change >= 0 ? '+' : ''}${stock.change.toStringAsFixed(2)} (${stock.changePercent.asPercent}%)',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: priceColor,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                      textAlign: TextAlign.right,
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
