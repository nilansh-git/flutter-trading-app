/// Utilities for sanitizing and validating user inputs safely.
class InputSanitizer {
  InputSanitizer._();

  static const int maxWatchlistNameLength = 24;

  /// Strips control characters, collapses repeated whitespace, and trims.
  static String sanitizeWatchlistName(String raw) {
    final noControl = raw.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), ' ');
    final collapsed = noControl.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (collapsed.length <= maxWatchlistNameLength) {
      return collapsed;
    }
    return collapsed.substring(0, maxWatchlistNameLength).trim();
  }

  /// Validates a watchlist name for non-empty, length, and uniqueness.
  static String? validateWatchlistName(
    String? raw, {
    Iterable<String> existingNames = const [],
    String? currentName,
  }) {
    if (raw == null) return 'Please enter a name';
    final noControl = raw.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), ' ');
    final collapsed = noControl.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (collapsed.isEmpty) {
      return 'Please enter a name';
    }
    if (collapsed.length > maxWatchlistNameLength) {
      return 'Name must be $maxWatchlistNameLength characters or fewer';
    }
    final lower = collapsed.toLowerCase();
    final currentLower = currentName?.trim().toLowerCase();
    final isDuplicate = existingNames.any((name) {
      final n = name.trim().toLowerCase();
      return n == lower && n != currentLower;
    });
    if (isDuplicate) {
      return 'A watchlist named "$collapsed" already exists';
    }
    return null;
  }
}
