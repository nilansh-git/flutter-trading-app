import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/utils/money_utils.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/common_widgets.dart';
import '../../buy_sell_ticket/views/buy_sell_ticket_screen.dart';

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
    final livePrice = stock?.lastPrice ?? holding.lastPrice;
    final currentValuePaise = MoneyUtils.toPaise(livePrice) * holding.quantity;
    final pnlPaise = currentValuePaise - holding.totalInvestedPaise;
    final currentValue = MoneyUtils.fromPaise(currentValuePaise);
    final pnl = MoneyUtils.fromPaise(pnlPaise);
    final pnlPercent = holding.totalInvestedPaise != 0
        ? (pnlPaise / holding.totalInvestedPaise) * 100
        : 0.0;

    final isProfit = pnlPaise >= 0;
    final color = isProfit ? AppTheme.primaryGreen : AppTheme.primaryRed;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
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
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              // Symbol & Qty/Avg
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      holding.symbol,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Qty: ${holding.quantity} • Avg: ${holding.averageCost.asCurrency}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppTheme.textSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // LTP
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
                            horizontal: 4, vertical: 2),
                        child: Text(
                          livePrice.asCurrency,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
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
                    Text(
                      'LTP',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),

              // Current Value & P&L
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      currentValue.asCurrency,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                      textAlign: TextAlign.right,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${pnl >= 0 ? '+' : ''}${pnl.asCurrency} (${pnlPercent.asPercent}%)',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: color,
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
    );
  }
}
