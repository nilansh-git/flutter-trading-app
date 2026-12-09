import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/models/order.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/utils/money_utils.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/common_widgets.dart';
import '../../../shared/widgets/sparkline.dart';

class BuySellTicketScreen extends ConsumerStatefulWidget {
  final String? initialSymbol;

  const BuySellTicketScreen({super.key, this.initialSymbol});

  @override
  ConsumerState<BuySellTicketScreen> createState() =>
      _BuySellTicketScreenState();
}

class _BuySellTicketScreenState extends ConsumerState<BuySellTicketScreen> {
  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  late String _selectedSymbol;
  OrderSide _side = OrderSide.buy;
  String? _errorMessage;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedSymbol = widget.initialSymbol ?? AppConstants.stockSymbols.first;
  }

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  int? _parseWholeQuantity(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.contains('.') || trimmed.contains(',')) return null;
    return int.tryParse(trimmed);
  }

  String? _validateQuantity(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter a quantity';
    }
    final trimmed = value.trim();
    final asDouble = double.tryParse(trimmed);
    if (asDouble == null) {
      return 'Enter a valid whole number';
    }
    if (trimmed.contains('.') || asDouble != asDouble.truncateToDouble()) {
      return 'Fractional quantities are not allowed';
    }
    final qty = int.tryParse(trimmed);
    if (qty == null || qty <= 0) {
      return 'Quantity must be a positive whole number';
    }
    if (qty > AppConstants.maxOrderQuantity) {
      return 'Max ${AppConstants.maxOrderQuantity} shares per order';
    }

    final stock = ref.read(stockPriceProvider(_selectedSymbol));
    if (stock == null) {
      return 'Market price unavailable';
    }

    if (_side == OrderSide.buy) {
      final orderValue = MoneyUtils.multiply(stock.lastPrice, qty);
      final wallet = ref.read(walletProvider);
      if (!wallet.hasSufficientBalance(orderValue)) {
        return 'Insufficient balance (need ${orderValue.asCurrency})';
      }
    } else {
      final holding = ref.read(holdingBySymbolProvider(_selectedSymbol));
      if (holding == null || holding.quantity <= 0) {
        return 'No holdings in $_selectedSymbol to sell';
      }
      if (qty > holding.quantity) {
        return 'Cannot sell $qty shares (held: ${holding.quantity})';
      }
    }
    return null;
  }

  Future<void> _submitOrder() async {
    if (_isSubmitting) return;
    setState(() => _errorMessage = null);

    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }

    final quantity = _parseWholeQuantity(_quantityController.text);
    if (quantity == null ||
        quantity <= 0 ||
        quantity > AppConstants.maxOrderQuantity) {
      _setError(
          'Quantity must be between 1 and ${AppConstants.maxOrderQuantity}');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final order = await ref.read(orderExecutionMutexProvider).synchronized(
        () async {
          // Read directly from MarketDataFeed for exact latest tick at submit.
          final stock =
              ref.read(marketDataFeedProvider).getPrice(_selectedSymbol) ??
                  ref.read(stockPriceProvider(_selectedSymbol));
          if (stock == null) {
            throw StateError('Stock not found in market data');
          }

          final price = stock.lastPrice;
          final value = MoneyUtils.multiply(price, quantity);

          if (_side == OrderSide.buy) {
            final wallet = ref.read(walletProvider);
            if (!wallet.hasSufficientBalance(value)) {
              throw StateError(
                  'Insufficient wallet balance. Need ${value.asCurrency}, available ${wallet.balance.asCurrency}');
            }
            final success =
                await ref.read(walletProvider.notifier).deduct(value);
            if (!success) {
              throw StateError('Insufficient wallet balance');
            }
            await ref
                .read(holdingsProvider.notifier)
                .buy(_selectedSymbol, quantity, price);
          } else {
            final holding = ref.read(holdingBySymbolProvider(_selectedSymbol));
            if (holding == null || holding.quantity <= 0) {
              throw StateError(
                  'You have no holdings in $_selectedSymbol to sell');
            }
            if (quantity > holding.quantity) {
              throw StateError(
                  'You only hold ${holding.quantity} shares of $_selectedSymbol');
            }
            await ref
                .read(holdingsProvider.notifier)
                .sell(_selectedSymbol, quantity);
            await ref.read(walletProvider.notifier).add(value);
          }

          final createdOrder = Order(
            symbol: _selectedSymbol,
            side: _side,
            quantity: quantity,
            price: price,
            value: value,
          );

          await ref.read(orderHistoryProvider.notifier).addOrder(createdOrder);
          return createdOrder;
        },
      );

      AppHaptics.medium();

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => OrderConfirmationScreen(order: order),
        ),
      );
    } on StateError catch (e) {
      _setError(e.message);
    } catch (e) {
      _setError('Order failed: $e');
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _setError(String message) {
    if (!mounted) return;
    setState(() => _errorMessage = message);
  }

  @override
  Widget build(BuildContext context) {
    final stock = ref.watch(stockPriceProvider(_selectedSymbol));
    final history = ref.watch(stockHistoryProvider(_selectedSymbol));
    final wallet = ref.watch(walletProvider);
    final holding = ref.watch(holdingBySymbolProvider(_selectedSymbol));

    final parsedQty = _parseWholeQuantity(_quantityController.text);
    final double? projectedValue =
        (stock != null && parsedQty != null && parsedQty > 0)
            ? MoneyUtils.multiply(stock.lastPrice, parsedQty)
            : null;

    final isBuy = _side == OrderSide.buy;
    final accentColor = isBuy ? AppTheme.primaryGreen : AppTheme.primaryRed;

    return Scaffold(
      appBar: AppBar(
        title: Text('$_selectedSymbol Ticket'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Stock selector
              DropdownButtonFormField<String>(
                initialValue: _selectedSymbol,
                decoration: const InputDecoration(
                  labelText: 'Stock Symbol',
                  prefixIcon: Icon(Icons.candlestick_chart),
                ),
                dropdownColor: Theme.of(context).colorScheme.surface,
                items: AppConstants.stockSymbols
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedSymbol = value;
                      _errorMessage = null;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),

              // Live price card
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Live LTP',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 4),
                          if (stock != null)
                            PriceFlash(
                              tickDirection: stock.tickDirection,
                              tickVersion: stock.tickVersion,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 4, vertical: 2),
                                child: Text(
                                  stock.lastPrice.asCurrency,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall
                                      ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures()
                                        ],
                                      ),
                                ),
                              ),
                            )
                          else
                            const Text('—'),
                        ],
                      ),
                      if (stock != null) ...[
                        Sparkline(
                          points: history,
                          color: stock.isUp
                              ? AppTheme.primaryGreen
                              : AppTheme.primaryRed,
                          width: 72,
                          height: 30,
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Day Change',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${stock.change >= 0 ? '+' : ''}${stock.change.toStringAsFixed(2)} (${stock.changePercent.asPercent}%)',
                              style: TextStyle(
                                color: stock.isUp
                                    ? AppTheme.primaryGreen
                                    : AppTheme.primaryRed,
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Side selection
              Row(
                children: [
                  Expanded(
                    child: _SideButton(
                      label: 'BUY',
                      selected: isBuy,
                      color: AppTheme.primaryGreen,
                      onTap: () {
                        AppHaptics.selection();
                        setState(() {
                          _side = OrderSide.buy;
                          _errorMessage = null;
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _SideButton(
                      label: 'SELL',
                      selected: !isBuy,
                      color: AppTheme.primaryRed,
                      onTap: () {
                        AppHaptics.selection();
                        setState(() {
                          _side = OrderSide.sell;
                          _errorMessage = null;
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Quantity input
              TextFormField(
                controller: _quantityController,
                keyboardType: const TextInputType.numberWithOptions(
                  signed: true,
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Quantity (whole shares)',
                  hintText: 'Enter positive whole number',
                  suffixIcon: !isBuy && holding != null && holding.quantity > 0
                      ? TextButton(
                          onPressed: () {
                            _quantityController.text =
                                holding.quantity.toString();
                            setState(() => _errorMessage = null);
                          },
                          child: const Text('MAX'),
                        )
                      : null,
                ),
                validator: _validateQuantity,
                onChanged: (_) => setState(() => _errorMessage = null),
              ),
              const SizedBox(height: 16),

              // Summary details card
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _SummaryRow(
                        label: 'Projected Order Value',
                        value: projectedValue?.asCurrency ?? '₹0.00',
                        bold: true,
                      ),
                      const Divider(height: 20),
                      _SummaryRow(
                        label: 'Available Balance',
                        value: wallet.balance.asCurrency,
                      ),
                      const SizedBox(height: 8),
                      _SummaryRow(
                        label: 'Held Quantity ($_selectedSymbol)',
                        value: '${holding?.quantity ?? 0} shares',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryRed.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.primaryRed),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline,
                          color: AppTheme.primaryRed),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            color: AppTheme.primaryRed,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              ElevatedButton(
                onPressed: _isSubmitting ? null : _submitOrder,
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentColor,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: Text(
                  _isSubmitting
                      ? 'Executing Order...'
                      : (isBuy ? 'Place Buy Order' : 'Place Sell Order'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SideButton extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _SideButton({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.18) : theme.cardColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? color : theme.dividerColor,
            width: selected ? 2 : 1,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: selected ? color : theme.textTheme.bodyMedium?.color,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
        ),
      ],
    );
  }
}

class OrderConfirmationScreen extends StatelessWidget {
  final Order order;

  const OrderConfirmationScreen({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final isBuy = order.side == OrderSide.buy;
    final color = isBuy ? AppTheme.primaryGreen : AppTheme.primaryRed;

    return Scaffold(
      appBar: AppBar(title: const Text('Order Confirmation')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_circle,
                  size: 64,
                  color: color,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Order Executed',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 12),
              Text(
                '${isBuy ? 'BUY' : 'SELL'} ${order.quantity} ${order.symbol}',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Executed at ${order.price.asCurrency} per share',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 16),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Order Value'),
                      Text(
                        order.value.asCurrency,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
