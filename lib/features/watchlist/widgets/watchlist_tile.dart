import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/common_widgets.dart';
import '../../../shared/widgets/sparkline.dart';

/// Dense, edge-to-edge hairline-divided watchlist row.
class WatchlistTile extends ConsumerWidget {
  final String symbol;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;
  final Widget? dragHandle;

  const WatchlistTile({
    super.key,
    required this.symbol,
    this.onTap,
    this.onRemove,
    this.dragHandle,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stock = ref.watch(stockPriceProvider(symbol));
    final history = ref.watch(stockHistoryProvider(symbol));
    final hasPrice = stock != null;
    final isUp = stock?.isUp ?? true;
    final priceColor = isUp ? AppTheme.primaryGreen : AppTheme.primaryRed;
    final companyName = AppConstants.stockNames[symbol] ?? symbol;
    final theme = Theme.of(context);

    return RepaintBoundary(
      child: Material(
        color: theme.scaffoldBackgroundColor,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: theme.dividerColor, width: 0.5),
              ),
            ),
            child: Row(
              children: [
                if (dragHandle != null) ...[
                  dragHandle!,
                  const SizedBox(width: 4),
                ],
                StockBadge(symbol: symbol, isUp: isUp, size: 32),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        symbol,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                          letterSpacing: 0.1,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'NSE • $companyName',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (hasPrice) ...[
                  Sparkline(
                    points: history,
                    color: priceColor,
                    width: 48,
                    height: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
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
                                fontSize: 14.5,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                              textAlign: TextAlign.right,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: ChangePillBadge(
                            change: stock.change,
                            changePercent: stock.changePercent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else
                  Expanded(
                    flex: 3,
                    child: ShimmerLoader(
                      width: 88,
                      height: 28,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                const SizedBox(width: 2),
                IconButton(
                  icon: Icon(Icons.close, size: 16, color: theme.hintColor),
                  onPressed: onRemove,
                  tooltip: 'Remove',
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 26, minHeight: 26),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
