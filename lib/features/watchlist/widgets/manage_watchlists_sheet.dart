import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/watchlist.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/utils/input_sanitizer.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/common_widgets.dart';

/// Modal bottom sheet to drag-reorder, create, rename, duplicate, or delete watchlists.
class ManageWatchlistsSheet extends ConsumerWidget {
  final String? selectedWatchlistId;
  final ValueChanged<String?> onSelectedChange;

  const ManageWatchlistsSheet({
    super.key,
    required this.selectedWatchlistId,
    required this.onSelectedChange,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final watchlists = ref.watch(watchlistsProvider);
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: theme.dividerColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Manage Watchlists',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'Drag handle to reorder tabs',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: () => _createWatchlist(context, ref, watchlists),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('New'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            if (watchlists.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Text('No watchlists yet. Tap New to create one.'),
              )
            else
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.5,
                ),
                child: ReorderableListView.builder(
                  shrinkWrap: true,
                  buildDefaultDragHandles: false,
                  itemCount: watchlists.length,
                  onReorderItem: (oldIndex, newIndex) {
                    AppHaptics.light();
                    ref.read(watchlistsProvider.notifier).reorderWatchlists(
                          oldIndex,
                          newIndex,
                          adjusted: true,
                        );
                  },
                  itemBuilder: (context, index) {
                    final wl = watchlists[index];
                    final isSelected = wl.id == selectedWatchlistId;

                    return ListTile(
                      key: ValueKey('manage-wl-${wl.id}'),
                      leading: ReorderableDragStartListener(
                        index: index,
                        child: Icon(
                          Icons.drag_handle,
                          color: theme.hintColor,
                        ),
                      ),
                      title: Row(
                        children: [
                          Flexible(
                            child: Text(
                              wl.name,
                              style: TextStyle(
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected
                                    ? AppTheme.primaryGreen
                                    : null,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: theme.dividerColor.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${wl.length}',
                              style: theme.textTheme.labelSmall,
                            ),
                          ),
                        ],
                      ),
                      onTap: () {
                        onSelectedChange(wl.id);
                        Navigator.pop(context);
                      },
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 19),
                            tooltip: 'Rename',
                            onPressed: () =>
                                _renameWatchlist(context, ref, wl, watchlists),
                          ),
                          IconButton(
                            icon: const Icon(Icons.copy_outlined, size: 19),
                            tooltip: 'Duplicate',
                            onPressed: () async {
                              final copy = await ref
                                  .read(watchlistsProvider.notifier)
                                  .duplicateWatchlist(wl.id);
                              if (copy != null) {
                                onSelectedChange(copy.id);
                              }
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline,
                                size: 19, color: AppTheme.primaryRed),
                            tooltip: 'Delete',
                            onPressed: () => _deleteWatchlist(
                                context, ref, wl, watchlists),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _createWatchlist(
    BuildContext context,
    WidgetRef ref,
    List<Watchlist> watchlists,
  ) async {
    final name = await showInputDialog(
      context,
      title: 'Create Watchlist',
      hintText: 'Enter watchlist name',
      validator: (value) => InputSanitizer.validateWatchlistName(
        value,
        existingNames: watchlists.map((w) => w.name),
      ),
    );
    if (name != null) {
      final clean = InputSanitizer.sanitizeWatchlistName(name);
      if (clean.isNotEmpty) {
        final created = await ref
            .read(watchlistsProvider.notifier)
            .createWatchlist(clean);
        onSelectedChange(created.id);
      }
    }
  }

  Future<void> _renameWatchlist(
    BuildContext context,
    WidgetRef ref,
    Watchlist wl,
    List<Watchlist> watchlists,
  ) async {
    final name = await showInputDialog(
      context,
      title: 'Rename Watchlist',
      initialValue: wl.name,
      hintText: 'Enter new name',
      validator: (value) => InputSanitizer.validateWatchlistName(
        value,
        existingNames: watchlists.map((w) => w.name),
        currentName: wl.name,
      ),
    );
    if (name != null) {
      final clean = InputSanitizer.sanitizeWatchlistName(name);
      if (clean.isNotEmpty) {
        await ref
            .read(watchlistsProvider.notifier)
            .renameWatchlist(wl.id, clean);
      }
    }
  }

  Future<void> _deleteWatchlist(
    BuildContext context,
    WidgetRef ref,
    Watchlist wl,
    List<Watchlist> watchlists,
  ) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete Watchlist',
      message: 'Delete "${wl.name}"? This action cannot be undone.',
      confirmText: 'Delete',
      isDestructive: true,
    );
    if (confirmed == true) {
      await ref.read(watchlistsProvider.notifier).deleteWatchlist(wl.id);
      final remaining = ref.read(watchlistsProvider);
      onSelectedChange(remaining.isNotEmpty ? remaining.first.id : null);
    }
  }
}
