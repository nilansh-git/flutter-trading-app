import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../shared/widgets/common_widgets.dart';
import '../../buy_sell_ticket/views/buy_sell_ticket_screen.dart';
import '../widgets/holding_header.dart';
import '../widgets/holding_tile.dart';

class HoldingsScreen extends ConsumerWidget {
  const HoldingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final symbolOrder = ref.watch(sortedHoldingSymbolsProvider);
    final wallet = ref.watch(walletProvider);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const Row(
          children: [
            AppLogoMark(size: 26),
            SizedBox(width: 10),
            Flexible(
              child: Text('Holdings', overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Center(
              child: Text(
                'Cash: ${wallet.balance.asCurrency}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ),
          ),
          const ThemeToggleButton(),
        ],
      ),
      body: symbolOrder.symbols.isEmpty
          ? EmptyStateWidget(
              icon: Icons.account_balance_outlined,
              title: 'No Holdings',
              subtitle: 'Place a Buy order to start building your portfolio',
              action: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => BuySellTicketScreen(
                        initialSymbol: AppConstants.stockSymbols.first,
                      ),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Buy Stock'),
              ),
            )
          : Column(
              children: [
                const HoldingsSummaryCard(),
                const HoldingsSortBar(),
                const TradingColumnHeader(
                  leftLabel: 'SYMBOL / WT',
                  centerLabel: 'LTP',
                  rightLabel: 'VALUE / P&L',
                ),
                Expanded(
                  child: ListView.builder(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.zero,
                    itemExtent: 82,
                    itemCount: symbolOrder.symbols.length,
                    itemBuilder: (context, index) {
                      final symbol = symbolOrder.symbols[index];
                      return HoldingTile(
                        key: ValueKey('holding-$symbol'),
                        symbol: symbol,
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
