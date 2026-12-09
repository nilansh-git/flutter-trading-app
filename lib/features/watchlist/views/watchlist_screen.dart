import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/models/watchlist.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/utils/input_sanitizer.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/common_widgets.dart';
import '../../buy_sell_ticket/views/buy_sell_ticket_screen.dart';
import '../widgets/add_stock_dialog.dart';
import '../widgets/manage_watchlists_sheet.dart';
import '../widgets/watchlist_header.dart';
import '../widgets/watchlist_tile.dart';

class WatchlistScreen extends ConsumerStatefulWidget {
  const WatchlistScreen({super.key});

  @override
  ConsumerState<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends ConsumerState<WatchlistScreen> {
  String? _selectedWatchlistId;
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

    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const Row(
          children: [
            AppLogoMark(size: 26),
            SizedBox(width: 10),
            Flexible(
              child: Text('Watchlists', overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [
          const ThemeToggleButton(),
          if (selectedWatchlist != null)
            PopupMenuButton<String>(
              tooltip: 'Watchlist options',
              offset: const Offset(0, 44),
              elevation: 8,
              color: theme.cardColor,
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: theme.dividerColor, width: 0.8),
              ),
              icon: const Icon(Icons.more_vert),
              onSelected: (action) =>
                  _handleMenuAction(action, selectedWatchlist!.id),
              itemBuilder: (context) => [
                _buildMenuOption(
                  context,
                  value: 'manage',
                  icon: Icons.reorder_rounded,
                  color: theme.colorScheme.primary,
                  title: 'Manage & Reorder',
                  subtitle: 'Organize all watchlists',
                ),
                _buildMenuOption(
                  context,
                  value: 'rename',
                  icon: Icons.edit_outlined,
                  color: AppTheme.accentBlue,
                  title: 'Rename',
                  subtitle: 'Change watchlist name',
                ),
                _buildMenuOption(
                  context,
                  value: 'duplicate',
                  icon: Icons.copy_rounded,
                  color: AppTheme.accentOrange,
                  title: 'Duplicate',
                  subtitle: 'Clone stocks to a new list',
                ),
                const PopupMenuDivider(height: 8),
                _buildMenuOption(
                  context,
                  value: 'delete',
                  icon: Icons.delete_outline_rounded,
                  color: AppTheme.primaryRed,
                  title: 'Delete',
                  subtitle: 'Remove this watchlist',
                  isDestructive: true,
                ),
              ],
            ),
        ],
        bottom: WatchlistHeader(
          watchlists: watchlists,
          selectedWatchlistId: _selectedWatchlistId,
          onSelect: (id) {
            AppHaptics.selection();
            setState(() => _selectedWatchlistId = id);
          },
          onCreate: _showCreateWatchlistDialog,
          onManage: _showManageWatchlistsSheet,
        ),
      ),
      body: selectedWatchlist == null
          ? _buildEmptyState()
          : _buildWatchlistContent(selectedWatchlist),
    );
  }

  Widget _buildEmptyState() {
    return EmptyStateWidget(
      icon: Icons.star_border,
      title: 'No Watchlists Yet',
      subtitle: 'Create your first watchlist to start tracking live stocks',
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
        subtitle: 'Add stocks to "${watchlist.name}" to track live prices',
        action: ElevatedButton.icon(
          onPressed: () => _showAddStockDialog(watchlist.id),
          icon: const Icon(Icons.add),
          label: const Text('Add Stocks'),
        ),
      );
    }

    final isFiltering = _searchQuery.trim().isNotEmpty;
    final filteredSymbols = isFiltering
        ? watchlist.stockSymbols.where((s) {
            final q = _searchQuery.trim().toLowerCase();
            final name = (AppConstants.stockNames[s] ?? '').toLowerCase();
            return s.toLowerCase().contains(q) || name.contains(q);
          }).toList()
        : watchlist.stockSymbols;

    final theme = Theme.of(context);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: TextField(
                    controller: _searchController,
                    style: const TextStyle(fontSize: 13.5),
                    textAlignVertical: TextAlignVertical.center,
                    decoration: InputDecoration(
                      hintText: 'Filter ${watchlist.name}...',
                      prefixIcon: const Icon(Icons.search, size: 18),
                      prefixIconConstraints: const BoxConstraints(
                        minWidth: 38,
                        maxHeight: 40,
                      ),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 0),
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
                        maxHeight: 40,
                      ),
                    ),
                    onChanged: (v) => setState(() => _searchQuery = v),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 40,
                child: FilledButton.tonalIcon(
                  onPressed: () => _showAddStockDialog(watchlist.id),
                  icon: const Icon(Icons.add, size: 17),
                  label: const Text(
                    'Add',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    backgroundColor:
                        theme.colorScheme.primary.withValues(alpha: 0.14),
                    foregroundColor: theme.colorScheme.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (isFiltering)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              'Clear filter to drag-reorder stocks',
              style: theme.textTheme.bodySmall,
            ),
          ),
        const TradingColumnHeader(
          leftLabel: 'SYMBOL',
          centerLabel: 'TREND',
          rightLabel: 'LTP / CHG',
        ),
        Expanded(
          child: filteredSymbols.isEmpty
              ? EmptyStateWidget(
                  icon: Icons.filter_alt_off,
                  title: 'No Matching Stocks',
                  subtitle:
                      'No stocks in "${watchlist.name}" match "$_searchQuery"',
                )
              : isFiltering
                  ? ListView.builder(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: EdgeInsets.zero,
                      itemCount: filteredSymbols.length,
                      itemBuilder: (context, index) {
                        final symbol = filteredSymbols[index];
                        return _buildDismissibleTile(
                          watchlist: watchlist,
                          symbol: symbol,
                          originalIndex:
                              watchlist.stockSymbols.indexOf(symbol),
                          showDragHandle: false,
                        );
                      },
                    )
                  : ReorderableListView.builder(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      buildDefaultDragHandles: false,
                      padding: EdgeInsets.zero,
                      itemCount: filteredSymbols.length,
                      itemBuilder: (context, index) {
                        final symbol = filteredSymbols[index];
                        return _buildDismissibleTile(
                          watchlist: watchlist,
                          symbol: symbol,
                          originalIndex: index,
                          showDragHandle: true,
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
                      footer: const SizedBox(height: 24),
                    ),
        ),
      ],
    );
  }

  Widget _buildDismissibleTile({
    required Watchlist watchlist,
    required String symbol,
    required int originalIndex,
    required bool showDragHandle,
  }) {
    return Dismissible(
      key: ValueKey('watchlist-${watchlist.id}-$symbol'),
      direction: DismissDirection.endToStart,
      background: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        color: AppTheme.primaryRed.withValues(alpha: 0.85),
        alignment: Alignment.centerRight,
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Remove',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
            SizedBox(width: 8),
            Icon(Icons.delete_outline, color: Colors.white),
          ],
        ),
      ),
      onDismissed: (_) =>
          _removeStockWithUndo(watchlist.id, symbol, originalIndex),
      child: WatchlistTile(
        symbol: symbol,
        onTap: () => _navigateToBuySell(symbol),
        onRemove: () =>
            _removeStockWithUndo(watchlist.id, symbol, originalIndex),
        dragHandle: showDragHandle
            ? ReorderableDragStartListener(
                index: originalIndex,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
                  child: Icon(Icons.drag_indicator,
                      size: 18, color: Theme.of(context).hintColor),
                ),
              )
            : null,
      ),
    );
  }

  Future<void> _removeStockWithUndo(
      String watchlistId, String symbol, int index) async {
    AppHaptics.light();
    await ref
        .read(watchlistsProvider.notifier)
        .removeStockFromWatchlist(watchlistId, symbol);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text('$symbol removed from watchlist'),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () {
            ref
                .read(watchlistsProvider.notifier)
                .insertStockAt(watchlistId, symbol, index);
          },
        ),
      ),
    );
  }

  void _showManageWatchlistsSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => ManageWatchlistsSheet(
        selectedWatchlistId: _selectedWatchlistId,
        onSelectedChange: (id) {
          if (mounted) {
            setState(() => _selectedWatchlistId = id);
          }
        },
      ),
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
      case 'manage':
        _showManageWatchlistsSheet();
        break;
      case 'rename':
        _showRenameDialog(watchlistId);
        break;
      case 'duplicate':
        ref
            .read(watchlistsProvider.notifier)
            .duplicateWatchlist(watchlistId)
            .then((copy) {
          if (copy != null && mounted) {
            setState(() => _selectedWatchlistId = copy.id);
          }
        });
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

  PopupMenuItem<String> _buildMenuOption(
    BuildContext context, {
    required String value,
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    bool isDestructive = false,
  }) {
    final theme = Theme.of(context);
    return PopupMenuItem<String>(
      value: value,
      height: 52,
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 17, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: isDestructive
                        ? AppTheme.primaryRed
                        : theme.textTheme.titleSmall?.color,
                  ),
                ),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
