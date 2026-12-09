import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/watchlist.dart';

/// Sleek Zerodha Kite-style underline tab strip for switching watchlists.
class WatchlistHeader extends ConsumerWidget implements PreferredSizeWidget {
  final List<Watchlist> watchlists;
  final String? selectedWatchlistId;
  final ValueChanged<String> onSelect;
  final VoidCallback? onManage;

  const WatchlistHeader({
    super.key,
    required this.watchlists,
    required this.selectedWatchlistId,
    required this.onSelect,
    this.onManage,
  });

  @override
  Size get preferredSize => const Size.fromHeight(44);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (watchlists.isEmpty) {
      return const SizedBox(height: 44);
    }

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
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: watchlists.length,
              itemBuilder: (context, index) {
                final watchlist = watchlists[index];
                final isSelected = watchlist.id == selectedWatchlistId;

                return InkWell(
                  onTap: () => onSelect(watchlist.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: isSelected ? activeColor : Colors.transparent,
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
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w500,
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
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          if (onManage != null)
            IconButton(
              icon: Icon(Icons.reorder, size: 19, color: theme.hintColor),
              tooltip: 'Manage & Reorder Watchlists',
              onPressed: onManage,
            ),
        ],
      ),
    );
  }
}
