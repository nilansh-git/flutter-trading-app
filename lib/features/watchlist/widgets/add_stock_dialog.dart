import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../shared/widgets/common_widgets.dart';

class AddStockDialog extends ConsumerStatefulWidget {
  final String watchlistId;

  const AddStockDialog({
    super.key,
    required this.watchlistId,
  });

  @override
  ConsumerState<AddStockDialog> createState() => _AddStockDialogState();
}

class _AddStockDialogState extends ConsumerState<AddStockDialog> {
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final watchlists = ref.watch(watchlistsProvider);
    final currentWatchlist = watchlists
        .where((w) => w.id == widget.watchlistId)
        .firstOrNull;
    final currentSymbols = currentWatchlist?.stockSymbols ?? const <String>[];

    final availableSymbols = AppConstants.stockSymbols
        .where((s) => !currentSymbols.contains(s))
        .where((s) => s.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();

    final theme = Theme.of(context);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      backgroundColor: theme.cardColor,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: theme.dividerColor, width: 0.8),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440, maxHeight: 520),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Add Stock',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 19,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Tap any stock to add it to ${currentWatchlist?.name ?? 'watchlist'}',
                          style:
                              theme.textTheme.bodySmall?.copyWith(fontSize: 11.5),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 42,
                child: TextField(
                  controller: _searchController,
                  style: const TextStyle(fontSize: 13.5),
                  textAlignVertical: TextAlignVertical.center,
                  decoration: InputDecoration(
                    hintText: 'Search stocks...',
                    prefixIcon: const Icon(Icons.search, size: 18),
                    prefixIconConstraints: const BoxConstraints(
                      minWidth: 38,
                      maxHeight: 42,
                    ),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 17),
                            padding: EdgeInsets.zero,
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    suffixIconConstraints: const BoxConstraints(
                      minWidth: 36,
                      maxHeight: 42,
                    ),
                  ),
                  onChanged: (value) => setState(() => _searchQuery = value),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: availableSymbols.isEmpty
                    ? EmptyStateWidget(
                        icon: Icons.check_circle_outline,
                        title: _searchQuery.isNotEmpty
                            ? 'No matching stocks'
                            : 'All stocks added',
                        subtitle: _searchQuery.isNotEmpty
                            ? 'Try a different symbol'
                            : 'This watchlist already contains all 10 available stocks',
                      )
                    : ListView.separated(
                        padding: EdgeInsets.zero,
                        itemCount: availableSymbols.length,
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          thickness: 0.5,
                          color: theme.dividerColor,
                        ),
                        itemBuilder: (context, index) {
                          final symbol = availableSymbols[index];
                          return _StockPickerTile(
                            symbol: symbol,
                            onAdd: () => _addStock(symbol),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                  ),
                  child: const Text(
                    'Done',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _addStock(String symbol) {
    ref
        .read(watchlistsProvider.notifier)
        .addStockToWatchlist(widget.watchlistId, symbol);
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$symbol added to watchlist'),
        duration: const Duration(milliseconds: 900),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class _StockPickerTile extends ConsumerWidget {
  final String symbol;
  final VoidCallback onAdd;

  const _StockPickerTile({
    required this.symbol,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stock = ref.watch(stockPriceProvider(symbol));
    final isUp = stock?.isUp ?? true;
    final companyName = AppConstants.stockNames[symbol] ?? symbol;
    final theme = Theme.of(context);

    return InkWell(
      onTap: onAdd,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        child: Row(
          children: [
            StockBadge(symbol: symbol, isUp: isUp, size: 32),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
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
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (stock != null) ...[
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    stock.lastPrice.asCurrency,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      color: theme.textTheme.bodyLarge?.color,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 2),
                  ChangePillBadge(
                    change: stock.change,
                    changePercent: stock.changePercent,
                    compact: true,
                  ),
                ],
              ),
            ],
            const SizedBox(width: 10),
            Icon(
              Icons.add_circle,
              size: 22,
              color: theme.colorScheme.primary,
            ),
          ],
        ),
      ),
    );
  }
}
