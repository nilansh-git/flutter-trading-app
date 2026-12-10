import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/common_widgets.dart';
import '../../../shared/widgets/sparkline.dart';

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
              ],
            ),
          ),
        ),
      ),
    );
  }
}
