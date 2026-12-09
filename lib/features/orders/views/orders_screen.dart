import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/models/order.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/utils/money_utils.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/common_widgets.dart';
import '../../buy_sell_ticket/views/buy_sell_ticket_screen.dart';

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  static final DateFormat _timeFormat = DateFormat('dd MMM, HH:mm:ss');
  static final DateFormat _fullTimeFormat =
      DateFormat('dd MMM yyyy • HH:mm:ss');

  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmResetDemo() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Reset Demo Account',
      message:
          'Reset wallet to ₹1,00,000.00 and clear all holdings, realized P&L, and order history?',
      confirmText: 'Reset Account',
      isDestructive: true,
    );
    if (confirmed == true) {
      await ref.read(tradeExecutorProvider).resetDemoAccount();
      AppHaptics.medium();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Demo account reset to ₹1,00,000.00'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showReceiptSheet(Order order) {
    final isBuy = order.side == OrderSide.buy;
    final sideColor = isBuy ? AppTheme.primaryGreen : AppTheme.primaryRed;
    final theme = Theme.of(context);
    final companyName = AppConstants.stockNames[order.symbol] ?? order.symbol;

    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.dividerColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  StockBadge(symbol: order.symbol, isUp: isBuy),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${order.symbol} • $companyName',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          _fullTimeFormat.format(order.timestamp),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: sideColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      isBuy ? 'BUY' : 'SELL',
                      style: TextStyle(
                        color: sideColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              _ReceiptRow(label: 'Order ID', value: order.id),
              const SizedBox(height: 8),
              _ReceiptRow(
                  label: 'Status',
                  value: order.status.name.toUpperCase(),
                  valueColor: AppTheme.primaryGreen),
              const SizedBox(height: 8),
              _ReceiptRow(label: 'Quantity', value: '${order.quantity} shares'),
              const SizedBox(height: 8),
              _ReceiptRow(
                  label: 'Execution LTP', value: order.price.asCurrency),
              const SizedBox(height: 8),
              _ReceiptRow(
                label: 'Total Value',
                value: order.value.asCurrency,
                bold: true,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            BuySellTicketScreen(initialSymbol: order.symbol),
                      ),
                    );
                  },
                  icon: const Icon(Icons.repeat),
                  label: Text('Trade ${order.symbol} Again'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allOrders = ref.watch(orderHistoryProvider);
    final orders = ref.watch(filteredOrdersProvider);
    final wallet = ref.watch(walletProvider);
    final realizedPaise = ref.watch(realizedPnlPaiseProvider);
    final realized = MoneyUtils.fromPaise(realizedPaise);
    final currentFilter = ref.watch(orderFilterProvider);
    final searchQuery = ref.watch(orderSearchQueryProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const Row(
          children: [
            AppLogoMark(size: 26),
            SizedBox(width: 10),
            Flexible(
              child: Text('Orders & Wallet', overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.restart_alt),
            tooltip: 'Reset Demo Account',
            onPressed: _confirmResetDemo,
          ),
          const ThemeToggleButton(),
          IconButton(
            icon: const Icon(Icons.add_shopping_cart),
            tooltip: 'New Order',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const BuySellTicketScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Available Wallet',
                            style: theme.textTheme.bodySmall),
                        const SizedBox(height: 4),
                        Text(
                          wallet.balance.asCurrency,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text('Realized P&L', style: theme.textTheme.bodySmall),
                        const SizedBox(height: 4),
                        Text(
                          '${realized >= 0 ? '+' : ''}${realized.asCurrency}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: realizedPaise >= 0
                                ? AppTheme.primaryGreen
                                : AppTheme.primaryRed,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('Orders', style: theme.textTheme.bodySmall),
                      const SizedBox(height: 4),
                      Text(
                        '${allOrders.length}',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (allOrders.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 6),
              child: SizedBox(
                height: 42,
                child: TextField(
                  controller: _searchController,
                  style: const TextStyle(fontSize: 13.5),
                  textAlignVertical: TextAlignVertical.center,
                  decoration: InputDecoration(
                    hintText: 'Search orders by symbol or ID...',
                    prefixIcon: const Icon(Icons.search, size: 18),
                    prefixIconConstraints: const BoxConstraints(
                      minWidth: 38,
                      maxHeight: 42,
                    ),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    suffixIcon: searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 17),
                            padding: EdgeInsets.zero,
                            onPressed: () {
                              _searchController.clear();
                              ref
                                  .read(orderSearchQueryProvider.notifier)
                                  .state = '';
                            },
                          )
                        : null,
                    suffixIconConstraints: const BoxConstraints(
                      minWidth: 36,
                      maxHeight: 42,
                    ),
                  ),
                  onChanged: (v) {
                    ref.read(orderSearchQueryProvider.notifier).state = v;
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
              child: Row(
                children: OrderFilter.values.map((filter) {
                  final selected = currentFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(filter.label,
                          style: const TextStyle(fontSize: 12)),
                      selected: selected,
                      onSelected: (_) {
                        AppHaptics.selection();
                        ref.read(orderFilterProvider.notifier).state = filter;
                      },
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
          Expanded(
            child: allOrders.isEmpty
                ? EmptyStateWidget(
                    icon: Icons.receipt_long_outlined,
                    title: 'No Orders Yet',
                    subtitle: 'Executed buy and sell orders will appear here',
                    action: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const BuySellTicketScreen(),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 10),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        textStyle: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Place Order'),
                    ),
                  )
                : orders.isEmpty
                    ? const EmptyStateWidget(
                        icon: Icons.filter_alt_off,
                        title: 'No Matching Orders',
                        subtitle: 'Try changing your side filter or search query',
                      )
                    : ListView.builder(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.zero,
                        itemCount: orders.length,
                        itemBuilder: (context, index) {
                          final order = orders[index];
                          final isBuy = order.side == OrderSide.buy;
                          final sideColor = isBuy
                              ? AppTheme.primaryGreen
                              : AppTheme.primaryRed;

                          return Material(
                            color: theme.scaffoldBackgroundColor,
                            child: InkWell(
                              onTap: () => _showReceiptSheet(order),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 11),
                                decoration: BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                        color: theme.dividerColor, width: 0.5),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 9, vertical: 5),
                                      decoration: BoxDecoration(
                                        color:
                                            sideColor.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(7),
                                      ),
                                      child: Text(
                                        isBuy ? 'BUY' : 'SELL',
                                        style: TextStyle(
                                          color: sideColor,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${order.symbol} • ${order.quantity} shares',
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '@ ${order.price.asCurrency} • ${_timeFormat.format(order.timestamp)}',
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                              fontFeatures: const [
                                                FontFeature.tabularFigures()
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      order.value.asCurrency,
                                      style:
                                          theme.textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures()
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;

  const _ReceiptRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: theme.textTheme.bodyMedium),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
              fontSize: bold ? 16 : 13.5,
              color: valueColor ?? theme.colorScheme.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
