import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/models/stock.dart';
import '../../core/providers/app_providers.dart';
import '../../core/utils/haptics.dart';
import '../theme/app_theme.dart';

/// Formats currency values in INR.
final NumberFormat _currencyFormat = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 2,
);

/// Formats percentage values with fixed 2 decimal places.
final NumberFormat _percentFormat = NumberFormat('+#0.00;-#0.00');

/// Formats quantity values.
final NumberFormat _quantityFormat = NumberFormat('#,##0.####');

/// Extension for formatting numbers.
extension NumberFormatting on num {
  String get asCurrency => _currencyFormat.format(this);

  String get asPercent => _percentFormat.format(this);

  String get asQuantity => _quantityFormat.format(this);
}

/// Briefly flashes green on an upward tick or red on a downward tick.
class PriceFlash extends StatefulWidget {
  final Widget child;
  final int tickDirection; // 1 = up, -1 = down, 0 = none
  final int tickVersion;
  final Duration duration;

  const PriceFlash({
    super.key,
    required this.child,
    required this.tickDirection,
    required this.tickVersion,
    this.duration = const Duration(milliseconds: 450),
  });

  @override
  State<PriceFlash> createState() => _PriceFlashState();
}

class _PriceFlashState extends State<PriceFlash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacityAnimation;
  Color _flashColor = Colors.transparent;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _opacityAnimation = Tween<double>(begin: 0.35, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  @override
  void didUpdateWidget(covariant PriceFlash oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tickVersion != oldWidget.tickVersion &&
        widget.tickDirection != 0) {
      _flashColor = widget.tickDirection > 0
          ? AppTheme.primaryGreen
          : AppTheme.primaryRed;
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _opacityAnimation,
        child: widget.child,
        builder: (context, child) {
          final alpha = _controller.isAnimating ? _opacityAnimation.value : 0.0;
          return DecoratedBox(
            decoration: BoxDecoration(
              color: alpha > 0
                  ? _flashColor.withValues(alpha: alpha)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
            ),
            child: child,
          );
        },
      ),
    );
  }
}

/// Stock price row widget - reusable for watchlist, holdings, live prices.
class StockPriceRow extends StatelessWidget {
  final Stock stock;
  final VoidCallback? onTap;
  final bool showFlash;
  final bool compact;

  const StockPriceRow({
    super.key,
    required this.stock,
    this.onTap,
    this.showFlash = true,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final isUp = stock.isUp;
    final priceColor = isUp ? AppTheme.primaryGreen : AppTheme.primaryRed;
    final changeText =
        '${stock.change >= 0 ? '+' : ''}${stock.change.toStringAsFixed(2)} (${stock.changePercent.asPercent}%)';

    final row = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 16,
          vertical: compact ? 8 : 12,
        ),
        child: Row(
          children: [
            SizedBox(
              width: compact ? 76 : 96,
              child: Text(
                stock.symbol,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: compact ? 14 : 16,
                    ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: Text(
                stock.lastPrice.asCurrency,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: compact ? 14 : 16,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                textAlign: TextAlign.right,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: Text(
                changeText,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: priceColor,
                      fontWeight: FontWeight.w500,
                      fontSize: compact ? 12 : 13,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                textAlign: TextAlign.right,
              ),
            ),
          ],
        ),
      ),
    );

    if (showFlash) {
      return PriceFlash(
        tickDirection: stock.tickDirection,
        tickVersion: stock.tickVersion,
        child: row,
      );
    }

    return row;
  }
}

/// Empty state widget.
class EmptyStateWidget extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  const EmptyStateWidget({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 48,
                color: AppTheme.primaryGreen,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[
              const SizedBox(height: 24),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Loading shimmer widget.
class ShimmerLoader extends StatefulWidget {
  final double width;
  final double height;
  final BorderRadius? borderRadius;

  const ShimmerLoader({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius,
  });

  @override
  State<ShimmerLoader> createState() => _ShimmerLoaderState();
}

class _ShimmerLoaderState extends State<ShimmerLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
    _animation = Tween<double>(begin: -1, end: 2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius ?? BorderRadius.circular(8),
            gradient: LinearGradient(
              colors: [
                Theme.of(context).cardColor,
                Theme.of(context).dividerColor.withValues(alpha: 0.35),
                Theme.of(context).cardColor,
              ],
              stops: [
                (_animation.value - 0.3).clamp(0.0, 1.0),
                _animation.value.clamp(0.0, 1.0),
                (_animation.value + 0.3).clamp(0.0, 1.0),
              ],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
          ),
        );
      },
    );
  }
}

/// Confirmation dialog.
Future<bool?> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmText = 'Confirm',
  String cancelText = 'Cancel',
  bool isDestructive = false,
}) {
  return showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(cancelText),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: ElevatedButton.styleFrom(
            backgroundColor:
                isDestructive ? AppTheme.primaryRed : AppTheme.primaryGreen,
          ),
          child: Text(confirmText),
        ),
      ],
    ),
  );
}

/// Input dialog for text entry.
Future<String?> showInputDialog(
  BuildContext context, {
  required String title,
  String? initialValue,
  String? hintText,
  String confirmText = 'Save',
  String cancelText = 'Cancel',
  TextInputType keyboardType = TextInputType.text,
  String? Function(String?)? validator,
}) {
  final controller = TextEditingController(text: initialValue);
  final formKey = GlobalKey<FormState>();

  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Form(
        key: formKey,
        child: TextFormField(
          controller: controller,
          decoration: InputDecoration(hintText: hintText),
          keyboardType: keyboardType,
          validator: validator,
          autofocus: true,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(cancelText),
        ),
        ElevatedButton(
          onPressed: () {
            if (formKey.currentState?.validate() ?? false) {
              Navigator.pop(context, controller.text.trim());
            }
          },
          child: Text(confirmText),
        ),
      ],
    ),
  );
}

/// AppBar / Rail button to toggle between Dark and Light trading themes.
class ThemeToggleButton extends ConsumerWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    final isDark = mode == ThemeMode.dark;

    return IconButton(
      icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
      tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
      onPressed: () {
        AppHaptics.selection();
        ref.read(themeModeProvider.notifier).toggle();
      },
    );
  }
}
