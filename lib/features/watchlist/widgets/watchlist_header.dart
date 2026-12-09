import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/watchlist.dart';
import '../../../shared/theme/app_theme.dart';

class WatchlistHeader extends ConsumerWidget implements PreferredSizeWidget {
  final List<Watchlist> watchlists;
  final String? selectedWatchlistId;
  final ValueChanged<String> onSelect;

  const WatchlistHeader({
    super.key,
    required this.watchlists,
    required this.selectedWatchlistId,
    required this.onSelect,
  });

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (watchlists.isEmpty) {
      return const SizedBox(height: 56);
    }

    final theme = Theme.of(context);
    return Container(
      height: 56,
      color: theme.colorScheme.surface,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: watchlists.length,
        itemBuilder: (context, index) {
          final watchlist = watchlists[index];
          final isSelected = watchlist.id == selectedWatchlistId;

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: ChoiceChip(
              label: Text(
                '${watchlist.name} (${watchlist.length})',
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  fontSize: 13,
                ),
              ),
              selected: isSelected,
              onSelected: (_) => onSelect(watchlist.id),
              selectedColor: AppTheme.primaryGreen.withValues(alpha: 0.2),
              backgroundColor: theme.cardColor,
              side: BorderSide(
                color: isSelected ? AppTheme.primaryGreen : theme.dividerColor,
                width: 1.5,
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
    );
  }
}
