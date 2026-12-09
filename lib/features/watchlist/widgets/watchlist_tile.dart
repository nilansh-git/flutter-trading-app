import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/app_providers.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/common_widgets.dart';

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
    final hasPrice = stock != null;
    final isUp = stock?.isUp ?? true;
    final priceColor = isUp ? AppTheme.primaryGreen : AppTheme.primaryRed;

    return RepaintBoundary(
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              if (dragHandle != null) ...[
                dragHandle!,
                const SizedBox(width: 4),
              ],
              Expanded(
                flex: 3,
                child: Text(
                  symbol,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: hasPrice
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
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
                                      fontWeight: FontWeight.w600,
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
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  color: priceColor,
                                  fontWeight: FontWeight.w500,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                            textAlign: TextAlign.right,
                          ),
                        ],
                      )
                    : ShimmerLoader(
                        width: 100,
                        height: 28,
                        borderRadius: BorderRadius.circular(4),
                      ),
              ),
              const SizedBox(width: 4),
              IconButton(
                icon: Icon(Icons.close,
                    size: 20, color: Theme.of(context).hintColor),
                onPressed: onRemove,
                tooltip: 'Remove',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}
