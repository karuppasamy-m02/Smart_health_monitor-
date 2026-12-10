import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/app_config.dart';
import '../models/health_alert.dart';
import '../models/health_data.dart';
import '../services/health_service.dart';
import '../widgets/alert_banner.dart';
import '../widgets/health_card.dart';
import '../widgets/health_chart.dart';
import '../widgets/status_views.dart';

enum _DashboardRange { live, h24, d7, d30 }

class DashboardScreen extends StatefulWidget {
  final HealthService service;
  final VoidCallback? onOpenAlerts;

  const DashboardScreen({
    super.key,
    required this.service,
    this.onOpenAlerts,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  _DashboardRange _range = _DashboardRange.live;

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  int _computeScore(HealthData? latest) {
    if (latest == null) return 94;
    int score = 100;
    final hr = latest.heartRate ?? 74;
    if (hr < 55 || hr > 105) score -= 18;
    final spo2 = latest.spo2 ?? 98;
    if (spo2 < 95) score -= 22;
    final sys = latest.systolicBP ?? 118;
    if (sys > 140) score -= 15;
    final temp = latest.temperature ?? 36.6;
    if (temp > 37.8) score -= 15;
    return score.clamp(40, 100);
  }

  AlertSeverity _hrStatus(int? hr) {
    if (hr == null) return AlertSeverity.normal;
    if (hr >= 120 || hr <= 45) return AlertSeverity.critical;
    if (hr > 100 || hr < 55) return AlertSeverity.warning;
    return AlertSeverity.normal;
  }

  AlertSeverity _spo2Status(double? spo2) {
    if (spo2 == null) return AlertSeverity.normal;
    if (spo2 < 90) return AlertSeverity.critical;
    if (spo2 < 95) return AlertSeverity.warning;
    return AlertSeverity.normal;
  }

  AlertSeverity _bpStatus(int? sys) {
    if (sys == null) return AlertSeverity.normal;
    if (sys >= 160) return AlertSeverity.critical;
    if (sys >= 140) return AlertSeverity.warning;
    return AlertSeverity.normal;
  }

  AlertSeverity _tempStatus(double? temp) {
    if (temp == null) return AlertSeverity.normal;
    if (temp >= 39.0) return AlertSeverity.critical;
    if (temp >= 37.8) return AlertSeverity.warning;
    return AlertSeverity.normal;
  }

  List<HealthData> _chartReadings(List<HealthData> all) {
    final now = DateTime.now();
    return switch (_range) {
      _DashboardRange.live => all.take(12).toList(),
      _DashboardRange.h24 =>
        all.where((r) => r.timestamp.isAfter(now.subtract(const Duration(hours: 24)))).toList(),
      _DashboardRange.d7 =>
        all.where((r) => r.timestamp.isAfter(now.subtract(const Duration(days: 7)))).toList(),
      _DashboardRange.d30 =>
        all.where((r) => r.timestamp.isAfter(now.subtract(const Duration(days: 30)))).toList(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final service = widget.service;
    final latest = service.latestReading;
    final readings = service.readings;
    final score = _computeScore(latest);

    final hrSpark = readings
        .take(10)
        .map((r) => r.heartRate?.toDouble())
        .whereType<double>()
        .toList()
        .reversed
        .toList();
    final spo2Spark = readings
        .take(10)
        .map((r) => r.spo2)
        .whereType<double>()
        .toList()
        .reversed
        .toList();
    final pulseSpark = readings
        .take(10)
        .map((r) => r.pulseRate?.toDouble())
        .whereType<double>()
        .toList()
        .reversed
        .toList();
    final tempSpark = readings
        .take(10)
        .map((r) => r.temperature)
        .whereType<double>()
        .toList()
        .reversed
        .toList();

    return RefreshIndicator(
      onRefresh: service.refreshData,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverAppBar(
            floating: true,
            titleSpacing: AppConfig.pagePadding,
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppConfig.primaryTeal.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    LucideIcons.heartPulse,
                    color: AppConfig.primaryTeal,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_greeting(), style: theme.textTheme.titleMedium),
                      Text(
                        DateFormat('EEEE, MMM d').format(DateTime.now()),
                        style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                onPressed: () => showDemoWarningSheet(context, service),
                tooltip: 'Demo Warning Triggers',
                icon: Badge(
                  isLabelVisible: service.unacknowledgedAlertCount > 0,
                  label: Text('${service.unacknowledgedAlertCount}'),
                  child: const Icon(LucideIcons.bellRing, size: 20),
                ),
              ),
              IconButton(
                onPressed: service.isLoading ? null : service.refreshData,
                tooltip: 'Refresh readings',
                icon: service.isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(LucideIcons.refreshCw, size: 20),
              ),
            ],
          ),
          SliverPadding(
            padding: const EdgeInsets.all(AppConfig.pagePadding),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                if (service.activeAlerts.isNotEmpty) ...[
                  ActiveAlertBanner(
                    alert: service.activeAlerts.first,
                    totalActive: service.activeAlerts.length,
                    onAcknowledge: () =>
                        service.acknowledgeAlert(service.activeAlerts.first.id),
                    onAcknowledgeAll: service.acknowledgeAllAlerts,
                  ),
                  const SizedBox(height: AppConfig.space16),
                ],
                if (service.isLoading && readings.isEmpty) ...[
                  const LoadingSkeletonCard(height: 120),
                  const SizedBox(height: AppConfig.space12),
                  const LoadingSkeletonCard(height: 140),
                ] else ...[
                  // Hero Health Score Card
                  _HeroScoreCard(
                    score: score,
                    isMock: service.isMockMode,
                    deviceId: service.deviceId,
                  ).animate().fadeIn(duration: 240.ms).slideY(begin: 0.04, end: 0),
                  const SizedBox(height: AppConfig.space16),

                  // Quick Actions Row
                  Row(
                    children: [
                      Expanded(
                        child: _QuickActionChip(
                          icon: LucideIcons.refreshCw,
                          label: 'Sync Now',
                          color: AppConfig.primaryTeal,
                          onTap: service.refreshData,
                        ),
                      ),
                      const SizedBox(width: AppConfig.space8),
                      Expanded(
                        child: _QuickActionChip(
                          icon: LucideIcons.zap,
                          label: 'Demo Alert',
                          color: AppConfig.statusWarning,
                          onTap: () => showDemoWarningSheet(context, service),
                        ),
                      ),
                      const SizedBox(width: AppConfig.space8),
                      Expanded(
                        child: _QuickActionChip(
                          icon: LucideIcons.shieldAlert,
                          label: 'Alerts (${service.unacknowledgedAlertCount})',
                          color: AppConfig.accentIndigo,
                          onTap: widget.onOpenAlerts ??
                              () => showDemoWarningSheet(context, service),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppConfig.space16),

                  // Responsive Vitals Grid
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cols = constraints.maxWidth >= 900
                          ? 4
                          : constraints.maxWidth >= 600
                              ? 3
                              : 2;
                      final cards = [
                        HealthCard(
                          title: 'Heart Rate',
                          value: '${latest?.heartRate ?? '--'}',
                          unit: 'BPM',
                          icon: LucideIcons.heartPulse,
                          accentColor: AppConfig.heartColor,
                          status: _hrStatus(latest?.heartRate),
                          sparklineData: hrSpark,
                          subtitle: 'Resting 60–100 BPM',
                        ),
                        HealthCard(
                          title: 'Blood Oxygen',
                          value: latest?.spo2 != null
                              ? latest!.spo2!.toStringAsFixed(1)
                              : '--',
                          unit: '%',
                          icon: LucideIcons.wind,
                          accentColor: AppConfig.oxygenColor,
                          status: _spo2Status(latest?.spo2),
                          sparklineData: spo2Spark,
                          subtitle: 'Healthy 95–100%',
                        ),
                        HealthCard(
                          title: 'Blood Pressure',
                          value: latest?.hasBloodPressure == true
                              ? '${latest!.systolicBP}/${latest.diastolicBP}'
                              : '--',
                          unit: 'mmHg',
                          icon: LucideIcons.gauge,
                          accentColor: AppConfig.bpColor,
                          status: _bpStatus(latest?.systolicBP),
                          subtitle: 'Target <120/80',
                        ),
                        HealthCard(
                          title: 'Temperature',
                          value: latest?.temperature != null
                              ? latest!.temperature!.toStringAsFixed(1)
                              : '--',
                          unit: '°C',
                          icon: LucideIcons.thermometer,
                          accentColor: AppConfig.temperatureColor,
                          status: _tempStatus(latest?.temperature),
                          sparklineData: tempSpark,
                          subtitle: 'Normal 36.1–37.2 °C',
                        ),
                        HealthCard(
                          title: 'Pulse Rate',
                          value: '${latest?.pulseRate ?? '--'}',
                          unit: 'BPM',
                          icon: LucideIcons.activity,
                          accentColor: AppConfig.pulseColor,
                          status: _hrStatus(latest?.pulseRate),
                          sparklineData: pulseSpark,
                          subtitle: 'Peripheral pulse',
                        ),
                      ];

                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: cards.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          crossAxisSpacing: AppConfig.space12,
                          mainAxisSpacing: AppConfig.space12,
                          mainAxisExtent: 154,
                        ),
                        itemBuilder: (_, i) => cards[i]
                            .animate()
                            .fadeIn(delay: (i * 40).ms, duration: 220.ms),
                      );
                    },
                  ),
                  const SizedBox(height: AppConfig.space16),

                  // Main Live Chart Card
                  Container(
                    padding: const EdgeInsets.all(AppConfig.cardPadding),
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
                              'Heart Rate Trend',
                              style: theme.textTheme.titleMedium,
                            ),
                            const Spacer(),
                            SegmentedButton<_DashboardRange>(
                              showSelectedIcon: false,
                              style: const ButtonStyle(
                                visualDensity: VisualDensity.compact,
                              ),
                              segments: const [
                                ButtonSegment(
                                    value: _DashboardRange.live, label: Text('Live')),
                                ButtonSegment(
                                    value: _DashboardRange.h24, label: Text('24h')),
                                ButtonSegment(
                                    value: _DashboardRange.d7, label: Text('7d')),
                                ButtonSegment(
                                    value: _DashboardRange.d30, label: Text('30d')),
                              ],
                              selected: {_range},
                              onSelectionChanged: (s) =>
                                  setState(() => _range = s.first),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppConfig.space12),
                        SizedBox(
                          height: 200,
                          child: HealthChart(
                            points: _chartReadings(readings)
                                .where((r) => r.heartRate != null)
                                .map((r) => HealthChartPoint(
                                      timestamp: r.timestamp,
                                      value: r.heartRate!.toDouble(),
                                    ))
                                .toList()
                                .reversed
                                .toList(),
                            color: AppConfig.primaryTeal,
                            unit: 'BPM',
                            height: 200,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppConfig.space16),

                  // Plain-Language Insights Card
                  _InsightsCard(score: score, latest: latest),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroScoreCard extends StatelessWidget {
  final int score;
  final bool isMock;
  final String deviceId;

  const _HeroScoreCard({
    required this.score,
    required this.isMock,
    required this.deviceId,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppConfig.primaryTeal.withValues(alpha: 0.16),
            AppConfig.accentIndigo.withValues(alpha: 0.10),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppConfig.primaryTeal.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          HealthScoreRing(score: score),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  score >= 85 ? 'Vitals Looking Great' : 'Attention Recommended',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Device: $deviceId • ${isMock ? 'Demo Mode' : 'Live Sync'}',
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

class _QuickActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: theme.dividerColor),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.textTheme.bodyLarge?.color,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InsightsCard extends StatelessWidget {
  final int score;
  final HealthData? latest;

  const _InsightsCard({required this.score, required this.latest});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tip = score >= 85
        ? 'Your resting heart rate and oxygen saturation are within healthy ranges. Keep up your hydration and light activity.'
        : 'One or more vitals are outside the optimal range. Rest for 5 minutes and re-measure to confirm.';

    return Container(
      padding: const EdgeInsets.all(AppConfig.cardPadding),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(AppConfig.borderRadius),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppConfig.accentIndigo.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              LucideIcons.sparkles,
              color: AppConfig.accentIndigo,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daily Health Insight',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(tip, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
