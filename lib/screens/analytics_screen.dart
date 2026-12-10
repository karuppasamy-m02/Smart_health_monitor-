import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/app_config.dart';
import '../models/health_data.dart';
import '../services/health_service.dart';
import '../widgets/alert_banner.dart';
import '../widgets/health_chart.dart';

enum _TimeRange { h24, d7, d30 }

enum _AnalyticsMetric { heartRate, spo2, pulseRate, temperature }

class AnalyticsScreen extends StatefulWidget {
  final HealthService service;

  const AnalyticsScreen({super.key, required this.service});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  _TimeRange _range = _TimeRange.h24;
  _AnalyticsMetric _metric = _AnalyticsMetric.heartRate;

  List<HealthData> _filteredReadings() {
    final now = DateTime.now();
    final cutoff = switch (_range) {
      _TimeRange.h24 => now.subtract(const Duration(hours: 24)),
      _TimeRange.d7 => now.subtract(const Duration(days: 7)),
      _TimeRange.d30 => now.subtract(const Duration(days: 30)),
    };
    return widget.service.readings
        .where((r) => r.timestamp.isAfter(cutoff))
        .toList();
  }

  int _computeHealthScore(List<HealthData> items) {
    if (items.isEmpty) return 92;
    final latest = items.first;
    int score = 100;
    final hr = latest.heartRate ?? 75;
    if (hr < 55 || hr > 105) score -= 18;
    final spo2 = latest.spo2 ?? 98;
    if (spo2 < 95) score -= 22;
    final sys = latest.systolicBP ?? 120;
    if (sys > 140) score -= 15;
    final temp = latest.temperature ?? 36.6;
    if (temp > 37.8) score -= 15;
    return score.clamp(40, 100);
  }

  List<double> _extractValues(List<HealthData> items) {
    final values = <double>[];
    for (final r in items) {
      final v = switch (_metric) {
        _AnalyticsMetric.heartRate => r.heartRate?.toDouble(),
        _AnalyticsMetric.spo2 => r.spo2,
        _AnalyticsMetric.pulseRate => r.pulseRate?.toDouble(),
        _AnalyticsMetric.temperature => r.temperature,
      };
      if (v != null) values.add(v);
    }
    return values;
  }

  Color get _metricColor => switch (_metric) {
        _AnalyticsMetric.heartRate => AppConfig.heartColor,
        _AnalyticsMetric.spo2 => AppConfig.oxygenColor,
        _AnalyticsMetric.pulseRate => AppConfig.pulseColor,
        _AnalyticsMetric.temperature => AppConfig.temperatureColor,
      };

  String get _metricUnit => switch (_metric) {
        _AnalyticsMetric.heartRate => 'BPM',
        _AnalyticsMetric.spo2 => '%',
        _AnalyticsMetric.pulseRate => 'BPM',
        _AnalyticsMetric.temperature => '°C',
      };

  String get _metricTitle => switch (_metric) {
        _AnalyticsMetric.heartRate => 'Heart Rate Trend',
        _AnalyticsMetric.spo2 => 'Blood Oxygen (SpO2)',
        _AnalyticsMetric.pulseRate => 'Pulse Rate Trend',
        _AnalyticsMetric.temperature => 'Body Temperature',
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = _filteredReadings();
    final values = _extractValues(items);
    final score = _computeHealthScore(items);

    final minVal =
        values.isEmpty ? 0.0 : values.reduce((a, b) => a < b ? a : b);
    final maxVal =
        values.isEmpty ? 0.0 : values.reduce((a, b) => a > b ? a : b);
    final avgVal = values.isEmpty
        ? 0.0
        : values.reduce((a, b) => a + b) / values.length;

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          floating: true,
          titleSpacing: AppConfig.pagePadding,
          title: const Text('Health Analytics'),
          actions: [
            IconButton(
              onPressed: () => showDemoWarningSheet(context, widget.service),
              tooltip: 'Demo Warning Triggers',
              icon: const Icon(LucideIcons.bellRing, size: 20),
            ),
          ],
        ),
        SliverPadding(
          padding: const EdgeInsets.all(AppConfig.pagePadding),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              _HealthScoreCard(score: score, readingCount: items.length)
                  .animate()
                  .fadeIn(duration: 300.ms)
                  .slideY(begin: 0.05, end: 0),
              const SizedBox(height: 16),
              // Time Range Selector
              SegmentedButton<_TimeRange>(
                segments: const [
                  ButtonSegment(value: _TimeRange.h24, label: Text('24 Hours')),
                  ButtonSegment(value: _TimeRange.d7, label: Text('7 Days')),
                  ButtonSegment(value: _TimeRange.d30, label: Text('30 Days')),
                ],
                selected: {_range},
                onSelectionChanged: (s) => setState(() => _range = s.first),
              ),
              const SizedBox(height: 14),
              // Metric Selector Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _MetricChip(
                      label: 'Heart Rate',
                      icon: LucideIcons.heartPulse,
                      color: AppConfig.heartColor,
                      selected: _metric == _AnalyticsMetric.heartRate,
                      onTap: () =>
                          setState(() => _metric = _AnalyticsMetric.heartRate),
                    ),
                    const SizedBox(width: 8),
                    _MetricChip(
                      label: 'SpO2',
                      icon: LucideIcons.wind,
                      color: AppConfig.oxygenColor,
                      selected: _metric == _AnalyticsMetric.spo2,
                      onTap: () =>
                          setState(() => _metric = _AnalyticsMetric.spo2),
                    ),
                    const SizedBox(width: 8),
                    _MetricChip(
                      label: 'Pulse',
                      icon: LucideIcons.activity,
                      color: AppConfig.pulseColor,
                      selected: _metric == _AnalyticsMetric.pulseRate,
                      onTap: () =>
                          setState(() => _metric = _AnalyticsMetric.pulseRate),
                    ),
                    const SizedBox(width: 8),
                    _MetricChip(
                      label: 'Temp',
                      icon: LucideIcons.thermometer,
                      color: AppConfig.temperatureColor,
                      selected: _metric == _AnalyticsMetric.temperature,
                      onTap: () => setState(
                          () => _metric = _AnalyticsMetric.temperature),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Min / Avg / Max Summary Row
              Row(
                children: [
                  Expanded(
                    child: _StatTile(
                      label: 'Minimum',
                      value: values.isEmpty
                          ? '--'
                          : '${minVal.toStringAsFixed(1)} $_metricUnit',
                      color: AppConfig.pulseColor,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatTile(
                      label: 'Average',
                      value: values.isEmpty
                          ? '--'
                          : '${avgVal.toStringAsFixed(1)} $_metricUnit',
                      color: _metricColor,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatTile(
                      label: 'Maximum',
                      value: values.isEmpty
                          ? '--'
                          : '${maxVal.toStringAsFixed(1)} $_metricUnit',
                      color: AppConfig.warningColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Trend Chart Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(AppConfig.borderRadius),
                  border: Border.all(color: theme.dividerColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          _metricTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${items.length} pts',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 220,
                      child: HealthChart(
                        points: items
                            .map((r) {
                              final v = switch (_metric) {
                                _AnalyticsMetric.heartRate =>
                                  r.heartRate?.toDouble(),
                                _AnalyticsMetric.spo2 => r.spo2,
                                _AnalyticsMetric.pulseRate =>
                                  r.pulseRate?.toDouble(),
                                _AnalyticsMetric.temperature => r.temperature,
                              };
                              return v == null
                                  ? null
                                  : HealthChartPoint(
                                      timestamp: r.timestamp,
                                      value: v,
                                    );
                            })
                            .whereType<HealthChartPoint>()
                            .toList()
                            .reversed
                            .toList(),
                        color: _metricColor,
                        unit: _metricUnit,
                        height: 220,
                      ),
                    ),
                  ],
                ),
              ),
            ]),
          ),
        ),
      ],
    );
  }
}

class _HealthScoreCard extends StatelessWidget {
  final int score;
  final int readingCount;

  const _HealthScoreCard({
    required this.score,
    required this.readingCount,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isGood = score >= 85;
    final color = isGood ? AppConfig.oxygenColor : AppConfig.warningColor;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: 0.20),
            theme.colorScheme.primary.withValues(alpha: 0.08),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.18),
              border: Border.all(color: color, width: 3),
            ),
            alignment: Alignment.center,
            child: Text(
              '$score',
              style: theme.textTheme.headlineMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isGood ? 'Optimal Wellness' : 'Attention Needed',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Based on $readingCount recent wearable readings',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _MetricChip({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.18) : theme.cardColor,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? color : theme.dividerColor,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: selected ? color : theme.iconTheme.color),
            const SizedBox(width: 6),
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: selected ? color : theme.textTheme.bodyLarge?.color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12)),
          const SizedBox(height: 6),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }
}
