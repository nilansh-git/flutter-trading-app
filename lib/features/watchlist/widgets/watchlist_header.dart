import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/watchlist.dart';
import '../../../shared/theme/app_theme.dart';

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
  Size get preferredSize => const Size.fromHeight(54);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (watchlists.isEmpty) {
      return const SizedBox(height: 54);
    }

    final theme = Theme.of(context);
    return Container(
      height: 54,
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

                return Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  child: ChoiceChip(
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          watchlist.name,
                          style: TextStyle(
                            fontWeight:
                                isSelected ? FontWeight.w600 : FontWeight.w400,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: (isSelected
                                    ? AppTheme.primaryGreen
                                    : theme.hintColor)
                                .withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${watchlist.length}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? AppTheme.primaryGreen
                                  : theme.textTheme.bodySmall?.color,
                            ),
                          ),
                        ),
                      ],
                    ),
                    selected: isSelected,
                    onSelected: (_) => onSelect(watchlist.id),
                    selectedColor: AppTheme.primaryGreen.withValues(alpha: 0.16),
                    backgroundColor: theme.cardColor,
                    side: BorderSide(
                      color: isSelected
                          ? AppTheme.primaryGreen
                          : theme.dividerColor,
                      width: 1.2,
                    ),
                    labelStyle: TextStyle(
                      color: isSelected
                          ? AppTheme.primaryGreen
                          : theme.colorScheme.onSurface,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  ),
                );
              },
            ),
          ),
          if (onManage != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton(
                icon: const Icon(Icons.reorder, size: 20),
                tooltip: 'Manage & Reorder Watchlists',
                onPressed: onManage,
              ),
            ),
        ],
      ),
    );
  }
}
