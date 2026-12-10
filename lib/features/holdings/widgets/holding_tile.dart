import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/utils/money_utils.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/common_widgets.dart';
import '../../buy_sell_ticket/views/buy_sell_ticket_screen.dart';

/// Dense, edge-to-edge hairline-divided holding row with allocation micro-bar.
class HoldingTile extends ConsumerWidget {
  final String symbol;

  const HoldingTile({super.key, required this.symbol});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final holding = ref.watch(holdingBySymbolProvider(symbol));
    if (holding == null || holding.isEmpty) {
      return const SizedBox.shrink();
    }

    final stock = ref.watch(stockPriceProvider(symbol));
    final totalInvestedAllPaise = ref.watch(totalInvestedPaiseProvider);
    final livePrice = stock?.lastPrice ?? holding.lastPrice;
    final currentValuePaise = MoneyUtils.toPaise(livePrice) * holding.quantity;
    final pnlPaise = currentValuePaise - holding.totalInvestedPaise;
    final currentValue = MoneyUtils.fromPaise(currentValuePaise);
    final pnl = MoneyUtils.fromPaise(pnlPaise);
    final pnlPercent = holding.totalInvestedPaise != 0
        ? (pnlPaise / holding.totalInvestedPaise) * 100
        : 0.0;

    final weightPct = totalInvestedAllPaise > 0
        ? (holding.totalInvestedPaise / totalInvestedAllPaise) * 100
        : 0.0;

    final isProfit = pnlPaise >= 0;
    final color = isProfit ? AppTheme.primaryGreen : AppTheme.primaryRed;
    final theme = Theme.of(context);

    return RepaintBoundary(
      child: Material(
        color: theme.scaffoldBackgroundColor,
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    BuySellTicketScreen(initialSymbol: holding.symbol),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: theme.dividerColor, width: 0.5),
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    StockBadge(
                        symbol: holding.symbol, isUp: isProfit, size: 30),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  holding.symbol,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${weightPct.toStringAsFixed(1)}%',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 1),
                          Text(
                            'Qty: ${holding.quantity} • Avg: ${holding.averageCost.asCurrency}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 11,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          PriceFlash(
                            tickDirection: stock?.tickDirection ?? 0,
                            tickVersion: stock?.tickVersion ?? 0,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 4, vertical: 1),
                              child: Text(
                                livePrice.asCurrency,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13.5,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                                textAlign: TextAlign.right,
                              ),
                            ),
                          ),
                          Text(
                            'LTP',
                            style: theme.textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            currentValue.asCurrency,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                            textAlign: TextAlign.right,
                          ),
                          const SizedBox(height: 1),
                          Text(
                            '${pnl >= 0 ? '+' : ''}${pnl.asCurrency} (${pnlPercent.asPercent}%)',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: color,
                              fontWeight: FontWeight.w600,
                              fontSize: 11,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                            textAlign: TextAlign.right,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: (weightPct / 100).clamp(0.0, 1.0),
                    minHeight: 2.5,
                    backgroundColor: theme.dividerColor.withValues(alpha: 0.3),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      color.withValues(alpha: 0.75),
                    ),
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
