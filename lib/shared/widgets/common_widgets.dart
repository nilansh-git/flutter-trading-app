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
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.85, end: 1.0),
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutBack,
              builder: (context, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 44,
                  color: AppTheme.primaryGreen,
                ),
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
    builder: (context) {
      final theme = Theme.of(context);
      return AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: theme.dividerColor, width: 0.8),
        ),
        title: Text(
          title,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 18.5,
          ),
        ),
        content: Text(
          message,
          style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(
              foregroundColor: theme.textTheme.bodyMedium?.color,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            child: Text(cancelText),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: isDestructive
                  ? AppTheme.primaryRed
                  : theme.colorScheme.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
            child: Text(confirmText),
          ),
        ],
      );
    },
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

/// Compact app brand logo rendered from assets with safe icon fallback.
class AppLogoMark extends StatelessWidget {
  final double size;

  const AppLogoMark({super.key, this.size = 28});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.25),
      child: Image.asset(
        'assets/images/app_logo.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (context, _, __) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppTheme.primaryGreen.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(size * 0.25),
          ),
          child: Icon(
            Icons.candlestick_chart,
            size: size * 0.65,
            color: AppTheme.primaryGreen,
          ),
        ),
      ),
    );
  }
}

/// Compact ticker monogram badge for trading rows.
class StockBadge extends StatelessWidget {
  final String symbol;
  final bool isUp;
  final double size;

  const StockBadge({
    super.key,
    required this.symbol,
    required this.isUp,
    this.size = 32,
  });

  @override
  Widget build(BuildContext context) {
    final accent = isUp ? AppTheme.primaryGreen : AppTheme.primaryRed;
    final label = symbol.length >= 2 ? symbol.substring(0, 2) : symbol;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: accent.withValues(alpha: 0.22), width: 0.8),
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: TextStyle(
          color: accent,
          fontWeight: FontWeight.w700,
          fontSize: 11,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

/// Pill-shaped price change badge with directional indicator and tabular figures.
class ChangePillBadge extends StatelessWidget {
  final double change;
  final double changePercent;
  final bool compact;

  const ChangePillBadge({
    super.key,
    required this.change,
    required this.changePercent,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final isUp = change >= 0;
    final color = isUp ? AppTheme.primaryGreen : AppTheme.primaryRed;
    final arrow = isUp ? '▲' : '▼';
    final changeStr = '${isUp ? '+' : ''}${change.toStringAsFixed(2)}';
    final pctStr = '${changePercent.asPercent}%';

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        compact ? '$arrow $pctStr' : '$changeStr ($pctStr)',
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: compact ? 11 : 11.5,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// Intraday Day-Low to Day-High visual range bar with current LTP indicator.
class RangeBar extends StatelessWidget {
  final double low;
  final double high;
  final double current;
  final Color color;

  const RangeBar({
    super.key,
    required this.low,
    required this.high,
    required this.current,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final span = high - low;
    final ratio = span <= 0 ? 0.5 : ((current - low) / span).clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final dotX = (width - 6) * ratio;
        return SizedBox(
          height: 8,
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Container(
                height: 3,
                width: width,
                decoration: BoxDecoration(
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Container(
                height: 3,
                width: (dotX + 3).clamp(0.0, width),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Positioned(
                left: dotX,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Pulsing status badge for Live / Stress / Paused market feed indicator.
class LiveFeedStatusDot extends StatefulWidget {
  final bool isRunning;
  final bool isStress;

  const LiveFeedStatusDot({
    super.key,
    required this.isRunning,
    this.isStress = false,
  });

  @override
  State<LiveFeedStatusDot> createState() => _LiveFeedStatusDotState();
}

class _LiveFeedStatusDotState extends State<LiveFeedStatusDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    if (widget.isRunning) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant LiveFeedStatusDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRunning && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.isRunning && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = !widget.isRunning
        ? Theme.of(context).hintColor
        : (widget.isStress ? AppTheme.accentOrange : AppTheme.primaryGreen);
    final label = !widget.isRunning
        ? 'PAUSED'
        : (widget.isStress ? 'STRESS' : 'LIVE');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final scale =
                  widget.isRunning ? (0.75 + _controller.value * 0.35) : 1.0;
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}

/// Sticky tabular column header strip for dense market lists.
class TradingColumnHeader extends StatelessWidget {
  final String leftLabel;
  final String? centerLabel;
  final String rightLabel;

  const TradingColumnHeader({
    super.key,
    required this.leftLabel,
    this.centerLabel,
    required this.rightLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labelStyle = theme.textTheme.labelSmall?.copyWith(
      fontWeight: FontWeight.w700,
      letterSpacing: 0.8,
      fontSize: 10.5,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(
          top: BorderSide(color: theme.dividerColor, width: 0.5),
          bottom: BorderSide(color: theme.dividerColor, width: 0.5),
        ),
      ),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text(leftLabel, style: labelStyle)),
          if (centerLabel != null)
            Expanded(
              flex: 2,
              child: Text(centerLabel!,
                  style: labelStyle, textAlign: TextAlign.center),
            ),
          Expanded(
            flex: 3,
            child: Text(rightLabel, style: labelStyle, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}
