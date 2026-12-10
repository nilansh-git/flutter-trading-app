import 'dart:math' as math;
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
    final initial = widget.initialSymbol;
    _selectedSymbol =
        (initial != null && AppConstants.validSymbolSet.contains(initial))
            ? initial
            : AppConstants.stockSymbols.first;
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

  void _setQuantityValue(int qty) {
    final clamped = qty.clamp(1, AppConstants.maxOrderQuantity);
    _quantityController.text = clamped.toString();
    _quantityController.selection =
        TextSelection.collapsed(offset: _quantityController.text.length);
    AppHaptics.selection();
    setState(() => _errorMessage = null);
  }

  void _addQuantityDelta(int delta) {
    final current = _parseWholeQuantity(_quantityController.text) ?? 0;
    _setQuantityValue(math.max(0, current) + delta);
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
      final order = await ref.read(tradeExecutorProvider).submitOrder(
            symbol: _selectedSymbol,
            side: _side,
            quantity: quantity,
          );

      AppHaptics.medium();

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => OrderConfirmationScreen(order: order),
        ),
      );
    } on TradeExecutionException catch (e) {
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
    // Re-validate active quantity inline whenever the selected stock's LTP ticks.
    ref.listen(stockPriceProvider(_selectedSymbol), (previous, next) {
      if (previous?.lastPrice != next?.lastPrice &&
          _quantityController.text.trim().isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _formKey.currentState?.validate();
          }
        });
      }
    });

    final stock = ref.watch(stockPriceProvider(_selectedSymbol));
    final history = ref.watch(stockHistoryProvider(_selectedSymbol));
    final wallet = ref.watch(walletProvider);
    final holding = ref.watch(holdingBySymbolProvider(_selectedSymbol));
    final theme = Theme.of(context);

    final parsedQty = _parseWholeQuantity(_quantityController.text);
    final int? projectedValuePaise =
        (stock != null && parsedQty != null && parsedQty > 0)
            ? MoneyUtils.toPaise(stock.lastPrice) * parsedQty
            : null;
    final double? projectedValue = projectedValuePaise != null
        ? MoneyUtils.fromPaise(projectedValuePaise)
        : null;

    final isBuy = _side == OrderSide.buy;
    final accentColor = isBuy ? AppTheme.primaryGreen : AppTheme.primaryRed;

    // Max affordable (Buy) or held (Sell)
    final pricePaise = stock != null ? MoneyUtils.toPaise(stock.lastPrice) : 0;
    final maxShares = isBuy
        ? (pricePaise > 0
            ? (wallet.balancePaise ~/ pricePaise)
                .clamp(0, AppConstants.maxOrderQuantity)
            : 0)
        : (holding?.quantity ?? 0);

    // Balance after order
    final int? balanceAfterPaise = projectedValuePaise != null
        ? (isBuy
            ? wallet.balancePaise - projectedValuePaise
            : wallet.balancePaise + projectedValuePaise)
        : null;

    // Post-trade holding quantity and projected average cost (on Buy)
    final currentHeld = holding?.quantity ?? 0;
    final int postTradeQty = (parsedQty != null && parsedQty > 0)
        ? (isBuy ? currentHeld + parsedQty : math.max(0, currentHeld - parsedQty))
        : currentHeld;

    double? projectedAvgCost;
    if (isBuy &&
        stock != null &&
        parsedQty != null &&
        parsedQty > 0 &&
        postTradeQty > 0) {
      final totalPaise =
          (holding?.totalInvestedPaise ?? 0) + (pricePaise * parsedQty);
      projectedAvgCost = MoneyUtils.fromPaise((totalPaise / postTradeQty).round());
    }

    // Simulated Bid/Ask spread around LTP
    final bidPrice = stock != null
        ? MoneyUtils.fromPaise(math.max(100, pricePaise - 25))
        : null;
    final askPrice =
        stock != null ? MoneyUtils.fromPaise(pricePaise + 25) : null;

    final companyName = AppConstants.stockNames[_selectedSymbol] ?? '';
    final sector = AppConstants.stockSectors[_selectedSymbol] ?? '';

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
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Stock Symbol',
                  prefixIcon: Icon(Icons.candlestick_chart),
                ),
                dropdownColor: theme.colorScheme.surface,
                items: AppConstants.stockSymbols
                    .map((s) => DropdownMenuItem(
                          value: s,
                          child: Text(
                            '$s — ${AppConstants.stockNames[s] ?? s}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ))
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    AppHaptics.selection();
                    setState(() {
                      _selectedSymbol = value;
                      _errorMessage = null;
                    });
                  }
                },
              ),
              const SizedBox(height: 14),

              // Live Quote Hero Card
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          StockBadge(
                            symbol: _selectedSymbol,
                            isUp: stock?.isUp ?? true,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  companyName,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  sector,
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          if (stock != null)
                            Sparkline(
                              points: history,
                              color: stock.isUp
                                  ? AppTheme.primaryGreen
                                  : AppTheme.primaryRed,
                              width: 84,
                              height: 34,
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Live LTP',
                                    style: theme.textTheme.labelSmall),
                                const SizedBox(height: 2),
                                if (stock != null)
                                  PriceFlash(
                                    tickDirection: stock.tickDirection,
                                    tickVersion: stock.tickVersion,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 4, vertical: 2),
                                      child: Text(
                                        stock.lastPrice.asCurrency,
                                        style: theme.textTheme.headlineSmall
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
                          ),
                          if (stock != null) ...[
                            const SizedBox(width: 8),
                            Flexible(
                              child: ChangePillBadge(
                                change: stock.change,
                                changePercent: stock.changePercent,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (stock != null) ...[
                        const SizedBox(height: 12),
                        RangeBar(
                          low: stock.dayLow,
                          high: stock.dayHigh,
                          current: stock.lastPrice,
                          color: stock.isUp
                              ? AppTheme.primaryGreen
                              : AppTheme.primaryRed,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('L: ${stock.dayLow.asCurrency}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                )),
                            Text('H: ${stock.dayHigh.asCurrency}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                )),
                          ],
                        ),
                        if (bidPrice != null && askPrice != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Bid ${bidPrice.asCurrency}  •  Ask ${askPrice.asCurrency}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Side selection (modern segmented pill switch)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: theme.dividerColor, width: 0.8),
                ),
                child: Row(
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
                    const SizedBox(width: 4),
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
              ),
              const SizedBox(height: 14),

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
                  suffixIcon: maxShares > 0
                      ? TextButton(
                          onPressed: () => _setQuantityValue(maxShares),
                          child: const Text('MAX'),
                        )
                      : null,
                ),
                validator: _validateQuantity,
                onChanged: (_) => setState(() => _errorMessage = null),
              ),
              const SizedBox(height: 10),

              // Quick quantity chips
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ActionChip(
                    label: const Text('+1'),
                    onPressed: () => _addQuantityDelta(1),
                    visualDensity: VisualDensity.compact,
                  ),
                  ActionChip(
                    label: const Text('+5'),
                    onPressed: () => _addQuantityDelta(5),
                    visualDensity: VisualDensity.compact,
                  ),
                  ActionChip(
                    label: const Text('+10'),
                    onPressed: () => _addQuantityDelta(10),
                    visualDensity: VisualDensity.compact,
                  ),
                  if (maxShares >= 4)
                    ActionChip(
                      label: const Text('25%'),
                      onPressed: () =>
                          _setQuantityValue((maxShares * 0.25).floor()),
                      visualDensity: VisualDensity.compact,
                    ),
                  if (maxShares >= 2)
                    ActionChip(
                      label: const Text('50%'),
                      onPressed: () =>
                          _setQuantityValue((maxShares * 0.50).floor()),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
              const SizedBox(height: 14),

              // Live Impact Preview Card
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
                      const Divider(height: 18),
                      _SummaryRow(
                        label: 'Available Balance',
                        value: wallet.balance.asCurrency,
                      ),
                      if (balanceAfterPaise != null) ...[
                        const SizedBox(height: 8),
                        _SummaryRow(
                          label: 'Balance After Order',
                          value: MoneyUtils.fromPaise(balanceAfterPaise)
                              .asCurrency,
                          valueColor: balanceAfterPaise < 0
                              ? AppTheme.primaryRed
                              : (isBuy ? null : AppTheme.primaryGreen),
                        ),
                      ],
                      const SizedBox(height: 8),
                      _SummaryRow(
                        label: 'Held Quantity ($_selectedSymbol)',
                        value: '$currentHeld shares'
                            '${postTradeQty != currentHeld ? ' → $postTradeQty' : ''}',
                      ),
                      if (projectedAvgCost != null) ...[
                        const SizedBox(height: 8),
                        _SummaryRow(
                          label: 'Projected Avg Cost',
                          value: projectedAvgCost.asCurrency,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),

              AnimatedSize(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                child: _errorMessage != null
                    ? Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Container(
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
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: ElevatedButton(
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
      borderRadius: BorderRadius.circular(9),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: selected
                ? (color == AppTheme.primaryGreen
                    ? const Color(0xFF042F24)
                    : Colors.white)
                : theme.textTheme.bodyMedium?.color,
            fontWeight: FontWeight.w700,
            fontSize: 14,
            letterSpacing: 0.5,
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
  final Color? valueColor;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                  fontSize: bold ? 16 : 14,
                  color: valueColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class OrderConfirmationScreen extends ConsumerWidget {
  final Order order;

  const OrderConfirmationScreen({super.key, required this.order});

  static final DateFormat _timeFormat = DateFormat('dd MMM yyyy, HH:mm:ss');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isBuy = order.side == OrderSide.buy;
    final color = isBuy ? AppTheme.primaryGreen : AppTheme.primaryRed;
    final wallet = ref.watch(walletProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Order Confirmation')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.6, end: 1.0),
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutBack,
                builder: (context, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: Container(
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
              ),
              const SizedBox(height: 20),
              Text(
                'Order Executed',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${isBuy ? 'BUY' : 'SELL'} ${order.quantity} ${order.symbol}',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 20),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _SummaryRow(
                        label: 'Execution Price',
                        value: order.price.asCurrency,
                      ),
                      const SizedBox(height: 10),
                      _SummaryRow(
                        label: 'Total Order Value',
                        value: order.value.asCurrency,
                        bold: true,
                      ),
                      const Divider(height: 20),
                      _SummaryRow(
                        label: 'Remaining Cash',
                        value: wallet.balance.asCurrency,
                      ),
                      const SizedBox(height: 10),
                      _SummaryRow(
                        label: 'Executed At',
                        value: _timeFormat.format(order.timestamp),
                      ),
                      const SizedBox(height: 10),
                      _SummaryRow(
                        label: 'Order ID',
                        value: order.id.substring(0, 8).toUpperCase(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),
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
