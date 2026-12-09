import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/common_widgets.dart';
import '../../../shared/widgets/sparkline.dart';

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

    return RepaintBoundary(
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                if (dragHandle != null) ...[
                  dragHandle!,
                  const SizedBox(width: 2),
                ],
                StockBadge(symbol: symbol, isUp: isUp),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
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
                      const SizedBox(height: 2),
                      Text(
                        companyName,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 11.5,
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
                  const SizedBox(width: 8),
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
                        const SizedBox(height: 3),
                        ChangePillBadge(
                          change: stock.change,
                          changePercent: stock.changePercent,
                          compact: true,
                        ),
                      ],
                    ),
                  ),
                ] else
                  Expanded(
                    flex: 3,
                    child: ShimmerLoader(
                      width: 96,
                      height: 30,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                const SizedBox(width: 2),
                IconButton(
                  icon: Icon(Icons.close,
                      size: 18, color: Theme.of(context).hintColor),
                  onPressed: onRemove,
                  tooltip: 'Remove',
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 28, minHeight: 28),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
