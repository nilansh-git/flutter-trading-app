import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/watchlist.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/utils/input_sanitizer.dart';
import '../../../shared/widgets/common_widgets.dart';
import '../../buy_sell_ticket/views/buy_sell_ticket_screen.dart';
import '../widgets/add_stock_dialog.dart';
import '../widgets/watchlist_header.dart';
import '../widgets/watchlist_tile.dart';

class WatchlistScreen extends ConsumerStatefulWidget {
  const WatchlistScreen({super.key});

  @override
  ConsumerState<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends ConsumerState<WatchlistScreen> {
  String? _selectedWatchlistId;

  @override
  Widget build(BuildContext context) {
    final watchlists = ref.watch(watchlistsProvider);

    Watchlist? selectedWatchlist;
    if (watchlists.isNotEmpty) {
      selectedWatchlist = watchlists.firstWhere(
        (w) => w.id == _selectedWatchlistId,
        orElse: () => watchlists.first,
      );
      _selectedWatchlistId = selectedWatchlist.id;
    } else {
      _selectedWatchlistId = null;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Watchlist'),
        actions: [
          const ThemeToggleButton(),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showCreateWatchlistDialog,
            tooltip: 'Create Watchlist',
          ),
          if (selectedWatchlist != null)
            PopupMenuButton<String>(
              onSelected: (action) =>
                  _handleMenuAction(action, selectedWatchlist!.id),
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'rename',
                  child: Row(
                    children: [
                      Icon(Icons.edit, size: 20),
                      SizedBox(width: 8),
                      Text('Rename'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete, size: 20, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Delete', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
        ],
        bottom: WatchlistHeader(
          watchlists: watchlists,
          selectedWatchlistId: _selectedWatchlistId,
          onSelect: (id) => setState(() => _selectedWatchlistId = id),
        ),
      ),
      body: selectedWatchlist == null
          ? _buildEmptyState()
          : _buildWatchlistContent(selectedWatchlist),
      floatingActionButton: selectedWatchlist != null
          ? FloatingActionButton(
              onPressed: () => _showAddStockDialog(selectedWatchlist!.id),
              tooltip: 'Add Stock',
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  Widget _buildEmptyState() {
    return EmptyStateWidget(
      icon: Icons.star_border,
      title: 'No Watchlists Yet',
      subtitle: 'Create your first watchlist to start tracking stocks',
      action: ElevatedButton.icon(
        onPressed: _showCreateWatchlistDialog,
        icon: const Icon(Icons.add),
        label: const Text('Create Watchlist'),
      ),
    );
  }

  Widget _buildWatchlistContent(Watchlist watchlist) {
    if (watchlist.isEmpty) {
      return EmptyStateWidget(
        icon: Icons.search_off,
        title: 'Watchlist is Empty',
        subtitle: 'Add stocks to start tracking live prices',
        action: ElevatedButton.icon(
          onPressed: () => _showAddStockDialog(watchlist.id),
          icon: const Icon(Icons.add),
          label: const Text('Add Stocks'),
        ),
      );
    }

    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: watchlist.stockSymbols.length,
      itemBuilder: (context, index) {
        final symbol = watchlist.stockSymbols[index];

        return WatchlistTile(
          key: ValueKey('watchlist-${watchlist.id}-$symbol'),
          symbol: symbol,
          onTap: () => _navigateToBuySell(symbol),
          onRemove: () => _removeStock(watchlist.id, symbol),
          dragHandle: ReorderableDragStartListener(
            index: index,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Icon(Icons.drag_indicator,
                  color: Theme.of(context).hintColor),
            ),
          ),
        );
      },
      onReorderItem: (oldIndex, newIndex) {
        AppHaptics.light();
        ref.read(watchlistsProvider.notifier).reorderStocks(
              watchlist.id,
              oldIndex,
              newIndex,
              adjusted: true,
            );
      },
      footer: const SizedBox(height: 88),
    );
  }

  void _showCreateWatchlistDialog() {
    final existingNames =
        ref.read(watchlistsProvider).map((w) => w.name).toList();
    showInputDialog(
      context,
      title: 'Create Watchlist',
      hintText: 'Enter watchlist name',
      validator: (value) => InputSanitizer.validateWatchlistName(
        value,
        existingNames: existingNames,
      ),
    ).then((name) async {
      if (name != null) {
        final clean = InputSanitizer.sanitizeWatchlistName(name);
        if (clean.isNotEmpty) {
          final created = await ref
              .read(watchlistsProvider.notifier)
              .createWatchlist(clean);
          if (mounted) {
            setState(() => _selectedWatchlistId = created.id);
          }
        }
      }
    });
  }

  void _showAddStockDialog(String watchlistId) {
    showDialog(
      context: context,
      builder: (context) => AddStockDialog(watchlistId: watchlistId),
    );
  }

  void _removeStock(String watchlistId, String symbol) {
    ref
        .read(watchlistsProvider.notifier)
        .removeStockFromWatchlist(watchlistId, symbol);
  }

  void _navigateToBuySell(String symbol) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BuySellTicketScreen(initialSymbol: symbol),
      ),
    );
  }

  void _handleMenuAction(String action, String watchlistId) {
    switch (action) {
      case 'rename':
        _showRenameDialog(watchlistId);
        break;
      case 'delete':
        _confirmDelete(watchlistId);
        break;
    }
  }

  void _showRenameDialog(String watchlistId) {
    final watchlists = ref.read(watchlistsProvider);
    final watchlist = watchlists.firstWhere((w) => w.id == watchlistId);
    final existingNames = watchlists.map((w) => w.name).toList();
    showInputDialog(
      context,
      title: 'Rename Watchlist',
      initialValue: watchlist.name,
      hintText: 'Enter new name',
      validator: (value) => InputSanitizer.validateWatchlistName(
        value,
        existingNames: existingNames,
        currentName: watchlist.name,
      ),
    ).then((name) {
      if (name != null) {
        final clean = InputSanitizer.sanitizeWatchlistName(name);
        if (clean.isNotEmpty) {
          ref
              .read(watchlistsProvider.notifier)
              .renameWatchlist(watchlistId, clean);
        }
      }
    });
  }

  void _confirmDelete(String watchlistId) {
    showConfirmDialog(
      context,
      title: 'Delete Watchlist',
      message:
          'Are you sure you want to delete this watchlist? This action cannot be undone.',
      confirmText: 'Delete',
      isDestructive: true,
    ).then((confirmed) async {
      if (confirmed == true) {
        await ref
            .read(watchlistsProvider.notifier)
            .deleteWatchlist(watchlistId);
        if (!mounted) return;
        final watchlists = ref.read(watchlistsProvider);
        setState(() {
          _selectedWatchlistId =
              watchlists.isNotEmpty ? watchlists.first.id : null;
        });
      }
    });
  }
}
