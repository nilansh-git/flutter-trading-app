import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/utils/money_utils.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/common_widgets.dart';

class HoldingsSummaryCard extends ConsumerWidget {
  const HoldingsSummaryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(holdingsSummaryProvider);
    final realizedPaise = ref.watch(realizedPnlPaiseProvider);
    final wallet = ref.watch(walletProvider);
    final symbolOrder = ref.watch(sortedHoldingSymbolsProvider);
    final holdings = ref.watch(holdingsProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final isProfit = summary.totalPnlPaise >= 0;
    final pnlColor = isProfit ? AppTheme.primaryGreen : AppTheme.primaryRed;
    final realized = MoneyUtils.fromPaise(realizedPaise);
    final realizedColor =
        realizedPaise >= 0 ? AppTheme.primaryGreen : AppTheme.primaryRed;

    // Build multi-color portfolio allocation segments
    final segments = <(Color, int)>[];
    for (var i = 0; i < symbolOrder.symbols.length; i++) {
      final sym = symbolOrder.symbols[i];
      final h = holdings[sym];
      if (h == null) continue;
      final livePrice =
          ref.watch(stockPriceProvider(sym))?.lastPrice ?? h.lastPrice;
      final valPaise = MoneyUtils.toPaise(livePrice) * h.quantity;
      if (valPaise > 0) {
        final color =
            AppTheme.allocationPalette[i % AppTheme.allocationPalette.length];
        segments.add((color, valPaise));
      }
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      decoration: BoxDecoration(
        gradient: isDark
            ? AppTheme.cardGradient
            : LinearGradient(
                colors: [
                  theme.cardColor,
                  AppTheme.primaryGreen.withValues(alpha: 0.05),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: pnlColor.withValues(alpha: 0.28),
          width: 0.9,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Portfolio Current Value',
                          style: theme.textTheme.bodySmall),
                      const SizedBox(height: 3),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          summary.totalCurrentValue.asCurrency,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('Unrealized P&L', style: theme.textTheme.bodySmall),
                      const SizedBox(height: 3),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          '${summary.totalPnl >= 0 ? '+' : ''}${summary.totalPnl.asCurrency}',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: pnlColor,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      ChangePillBadge(
                        change: summary.totalPnl,
                        changePercent: summary.totalPnlPercent,
                        compact: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (segments.isNotEmpty) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: SizedBox(
                  height: 5,
                  child: Row(
                    children: segments
                        .map(
                          (seg) => Expanded(
                            flex: seg.$2,
                            child: Container(color: seg.$1),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),
            ],
            const Divider(height: 20),
            Row(
              children: [
                Expanded(
                  child: _MetricTile(
                    label: 'Invested',
                    value: summary.totalInvested.asCurrency,
                  ),
                ),
                Expanded(
                  child: _MetricTile(
                    label: 'Realized P&L',
                    value: '${realized >= 0 ? '+' : ''}${realized.asCurrency}',
                    valueColor: realizedColor,
                  ),
                ),
                Expanded(
                  child: _MetricTile(
                    label: 'Available Cash',
                    value: wallet.balance.asCurrency,
                    alignEnd: true,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool alignEnd;

  const _MetricTile({
    required this.label,
    required this.value,
    this.valueColor,
    this.alignEnd = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelSmall),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: valueColor ?? theme.colorScheme.onSurface,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class HoldingsSortBar extends ConsumerWidget {
  const HoldingsSortBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentSort = ref.watch(holdingsSortProvider);
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(color: theme.dividerColor, width: 0.5),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Sort by',
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: DropdownButton<HoldingsSortOption>(
              dropdownColor: theme.colorScheme.surface,
              value: currentSort,
              isExpanded: true,
              alignment: AlignmentDirectional.centerEnd,
              underline: const SizedBox.shrink(),
              items: HoldingsSortOption.values
                  .map(
                    (option) => DropdownMenuItem(
                      value: option,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          option.label,
                          style: const TextStyle(fontSize: 12.5),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  AppHaptics.selection();
                  ref.read(holdingsSortProvider.notifier).state = value;
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
