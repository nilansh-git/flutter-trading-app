import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/watchlist.dart';

/// Sleek underline tab strip for switching, creating, and managing watchlists.
class WatchlistHeader extends ConsumerWidget implements PreferredSizeWidget {
  final List<Watchlist> watchlists;
  final String? selectedWatchlistId;
  final ValueChanged<String> onSelect;
  final VoidCallback? onCreate;
  final VoidCallback? onManage;

  const WatchlistHeader({
    super.key,
    required this.watchlists,
    required this.selectedWatchlistId,
    required this.onSelect,
    this.onCreate,
    this.onManage,
  });

  @override
  Size get preferredSize => const Size.fromHeight(44);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final activeColor = theme.colorScheme.primary;

    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: theme.dividerColor, width: 0.6),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: watchlists.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'No watchlists',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  )
                : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    itemCount: watchlists.length,
                    itemBuilder: (context, index) {
                      final watchlist = watchlists[index];
                      final isSelected = watchlist.id == selectedWatchlistId;

                      return InkWell(
                        onTap: () => onSelect(watchlist.id),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: isSelected
                                    ? activeColor
                                    : Colors.transparent,
                                width: 2.5,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                watchlist.name,
                                style: TextStyle(
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  fontSize: 13.5,
                                  color: isSelected
                                      ? activeColor
                                      : theme.textTheme.bodyMedium?.color,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '${watchlist.length}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: isSelected
                                      ? activeColor
                                      : theme.hintColor,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (onCreate != null)
            IconButton(
              icon: Icon(Icons.add_circle_outline,
                  size: 19, color: activeColor),
              tooltip: 'Create Watchlist',
              onPressed: onCreate,
              visualDensity: VisualDensity.compact,
            ),
          if (onManage != null && watchlists.isNotEmpty)
            IconButton(
              icon: Icon(Icons.reorder, size: 19, color: theme.hintColor),
              tooltip: 'Manage & Reorder Watchlists',
              onPressed: onManage,
              visualDensity: VisualDensity.compact,
            ),
        ],
      ),
    );
  }
}
