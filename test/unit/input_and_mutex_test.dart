import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/utils/async_mutex.dart';
import 'package:trading_app/core/utils/input_sanitizer.dart';

void main() {
  group('InputSanitizer', () {
    test('sanitizes control chars, whitespace, and enforces max length', () {
      expect(
        InputSanitizer.sanitizeWatchlistName('  My\n\tWatchlist\x00  '),
        'My Watchlist',
      );
      expect(
        InputSanitizer.sanitizeWatchlistName('A' * 40).length,
        InputSanitizer.maxWatchlistNameLength,
      );
    });

    test('rejects blank, oversized, and duplicate names', () {
      expect(InputSanitizer.validateWatchlistName('   '), isNotNull);
      expect(
        InputSanitizer.validateWatchlistName('X' * 30),
        contains('${InputSanitizer.maxWatchlistNameLength}'),
      );
      expect(
        InputSanitizer.validateWatchlistName(
          'tech stocks',
          existingNames: ['Tech Stocks', 'Banking'],
        ),
        contains('already exists'),
      );
      // Allows renaming same watchlist to different casing
      expect(
        InputSanitizer.validateWatchlistName(
          'tech stocks',
          existingNames: ['Tech Stocks', 'Banking'],
          currentName: 'Tech Stocks',
        ),
        isNull,
      );
    });
  });

  group('AsyncMutex', () {
    test('serializes concurrent read-modify-write operations without races',
        () async {
      final mutex = AsyncMutex();
      var balance = 100;
      final orderLog = <int>[];

      await Future.wait(
        List.generate(5, (i) {
          return mutex.synchronized(() async {
            final snapshot = balance;
            await Future<void>.delayed(const Duration(milliseconds: 5));
            balance = snapshot - 10;
            orderLog.add(i);
          });
        }),
      );

      expect(balance, 50);
      expect(orderLog, [0, 1, 2, 3, 4]);
    });
  });
}
