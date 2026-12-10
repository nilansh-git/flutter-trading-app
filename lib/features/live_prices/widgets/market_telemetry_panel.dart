import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/market_data_feed.dart';
import '../../../core/utils/haptics.dart';
import '../../../shared/theme/app_theme.dart';

/// Compact market advancers/decliners pill for the Live Market control strip.
class CompactBreadthPill extends ConsumerWidget {
  const CompactBreadthPill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (adv, dec) = ref.watch(
      marketPulseProvider.select((p) => (p.advancers, p.decliners)),
    );
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.dividerColor, width: 0.7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$adv▲',
            style: const TextStyle(
              color: AppTheme.primaryGreen,
              fontWeight: FontWeight.w700,
              fontSize: 12,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 4),
          Text(
            '$dec▼',
            style: const TextStyle(
              color: AppTheme.primaryRed,
              fontWeight: FontWeight.w700,
              fontSize: 12,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Collapsible debug/stress telemetry panel for configuring the mock feed tick rate.
class StressTelemetryPanel extends ConsumerStatefulWidget {
  final int tickInterval;

  const StressTelemetryPanel({super.key, required this.tickInterval});

  @override
  ConsumerState<StressTelemetryPanel> createState() =>
      _StressTelemetryPanelState();
}

class _StressTelemetryPanelState extends ConsumerState<StressTelemetryPanel> {
  Timer? _refreshTimer;
  FeedTelemetry _telemetry = const FeedTelemetry(
    ticksPerSecond: 0,
    updatesPerSecond: 0,
    tickIntervalMs: AppConstants.defaultTickIntervalMs,
    isRunning: false,
  );
  double _avgFrameMs = 0;

  @override
  void initState() {
    super.initState();
    _telemetry = ref.read(marketDataFeedProvider).telemetry;
    _refreshTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!mounted) return;
      setState(() {
        _telemetry = ref.read(marketDataFeedProvider).telemetry;
      });
    });
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
  }

  void _onTimings(List<FrameTiming> timings) {
    if (!mounted || timings.isEmpty) return;
    final totalUs = timings.fold<int>(
      0,
      (sum, t) => sum + t.totalSpan.inMicroseconds,
    );
    _avgFrameMs = (totalUs / timings.length) / 1000.0;
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const presets = <(String, int)>[
      ('Slow (1s)', 1000),
      ('Normal (500ms)', AppConstants.defaultTickIntervalMs),
      ('Fast (150ms)', 150),
      ('Stress (50ms)', AppConstants.stressTickIntervalMs),
    ];

    final theme = Theme.of(context);
    final feed = ref.read(marketDataFeedProvider);
    final fpsEstimate =
        _avgFrameMs > 0 ? (1000 / _avgFrameMs).clamp(1, 120).round() : 60;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(bottom: BorderSide(color: theme.dividerColor)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Mock Feed & Stress Telemetry',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    if (feed.isRunning) {
                      feed.pause();
                    } else {
                      feed.resume();
                    }
                    _telemetry = feed.telemetry;
                  });
                },
                icon: Icon(
                  feed.isRunning ? Icons.pause_circle : Icons.play_circle,
                  size: 16,
                ),
                label: Text(feed.isRunning ? 'Pause' : 'Resume'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: presets.map((preset) {
              final isSelected = widget.tickInterval == preset.$2;
              return ChoiceChip(
                label: Text(preset.$1, style: const TextStyle(fontSize: 11.5)),
                selected: isSelected,
                onSelected: (_) {
                  AppHaptics.selection();
                  ref.read(tickIntervalProvider.notifier).state = preset.$2;
                },
                visualDensity: VisualDensity.compact,
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _TelemetryChip(
                label: 'Ticks/s',
                value: '${_telemetry.ticksPerSecond}',
              ),
              const SizedBox(width: 8),
              _TelemetryChip(
                label: 'Updates/s',
                value: '${_telemetry.updatesPerSecond}',
                highlight: _telemetry.updatesPerSecond >= 50,
              ),
              const SizedBox(width: 8),
              _TelemetryChip(
                label: 'UI Frame',
                value: _avgFrameMs > 0
                    ? '$fpsEstimate fps (${_avgFrameMs.toStringAsFixed(1)}ms)'
                    : '60 fps',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TelemetryChip extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _TelemetryChip({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: highlight
              ? AppTheme.accentOrange.withValues(alpha: 0.14)
              : theme.cardColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: highlight ? AppTheme.accentOrange : theme.dividerColor,
            width: 0.7,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.textTheme.labelSmall),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: highlight ? AppTheme.accentOrange : null,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
