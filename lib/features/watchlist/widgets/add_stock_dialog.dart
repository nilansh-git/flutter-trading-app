import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../shared/theme/app_theme.dart';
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

    return AlertDialog(
      title: const Text('Add Stock'),
      content: SizedBox(
        width: double.maxFinite,
        height: 400,
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search stocks...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
              ),
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
            const SizedBox(height: 16),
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
                  : ListView.builder(
                      itemCount: availableSymbols.length,
                      itemBuilder: (context, index) {
                        final symbol = availableSymbols[index];
                        return _StockPickerTile(
                          symbol: symbol,
                          onAdd: () => _addStock(symbol),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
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

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: AppTheme.primaryGreen.withValues(alpha: 0.1),
        child: Text(
          symbol.substring(0, 1),
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: AppTheme.primaryGreen,
          ),
        ),
      ),
      title: Text(
        symbol,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: stock != null
          ? Text(
              '${stock.lastPrice.asCurrency}  ${stock.change >= 0 ? '+' : ''}${stock.change.toStringAsFixed(2)} (${stock.changePercent.asPercent}%)',
              style: TextStyle(
                color: stock.isUp ? AppTheme.primaryGreen : AppTheme.primaryRed,
                fontWeight: FontWeight.w500,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            )
          : null,
      trailing: IconButton(
        icon: const Icon(Icons.add_circle, color: AppTheme.primaryGreen),
        onPressed: onAdd,
      ),
      onTap: onAdd,
    );
  }
}
