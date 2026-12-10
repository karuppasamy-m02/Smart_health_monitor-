import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/app_config.dart';
import '../services/health_service.dart';
import '../widgets/alert_banner.dart';
import '../widgets/health_card.dart';
import '../widgets/health_chart.dart';

class DashboardScreen extends StatelessWidget {
  final HealthService service;

  const DashboardScreen({super.key, required this.service});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final latest = service.latestReading;
    final readings = service.readings;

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
                    color: theme.colorScheme.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    AppConfig.appLogoIcon,
                    color: theme.colorScheme.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(AppConfig.appName),
                      Text(
                        _syncStatusText(),
                        style: theme.textTheme.bodyMedium?.copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              _ConnectionBadge(
                isConnected: service.isConnected,
                isMock: service.isMockMode,
              ),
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
                  const SizedBox(height: AppConfig.itemSpacing),
                ],
                if (service.errorMessage != null) ...[
                  _ErrorBanner(
                    message: service.errorMessage!,
                    onRetry: service.refreshData,
                  ),
                  const SizedBox(height: AppConfig.itemSpacing),
                ],
                if (service.isLoading && latest == null)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 80),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (latest == null)
                  _EmptyDashboard(onRefresh: service.refreshData)
                else ...[
                  // Heart Rate Card with preview chart
                  HealthCard(
                    title: 'Heart Rate',
                    value: '${latest.heartRate ?? '--'}',
                    unit: 'BPM',
                    icon: Icons.favorite_rounded,
                    accentColor: AppConfig.heartColor,
                    isDemo: latest.isDemo,
                    trendText: _trendLabel(readings.map((e) => e.heartRate?.toDouble()).toList()),
                    subtitle: 'Updated ${DateFormat('MMM d, HH:mm').format(latest.timestamp)}',
                    footer: HealthChart(
                      points: readings
                          .take(12)
                          .where((e) => e.heartRate != null)
                          .map((e) => HealthChartPoint(
                                timestamp: e.timestamp,
                                value: e.heartRate!.toDouble(),
                              ))
                          .toList(),
                      color: AppConfig.heartColor,
                      unit: 'BPM',
                      height: 120,
                      showGrid: false,
                      showLabels: false,
                    ),
                  ),
                  const SizedBox(height: AppConfig.itemSpacing),

                  // Pulse & Blood Oxygen Row
                  Row(
                    children: [
                      Expanded(
                        child: HealthCard(
                          title: 'Pulse',
                          value: '${latest.pulseRate ?? '--'}',
                          unit: 'BPM',
                          icon: Icons.timeline_rounded,
                          accentColor: AppConfig.pulseColor,
                          isDemo: latest.isDemo,
                          subtitle: 'Peripheral pulse',
                          footer: HealthChart(
                            points: readings
                                .take(8)
                                .where((e) => e.pulseRate != null)
                                .map((e) => HealthChartPoint(
                                      timestamp: e.timestamp,
                                      value: e.pulseRate!.toDouble(),
                                    ))
                                .toList(),
                            color: AppConfig.pulseColor,
                            unit: 'BPM',
                            height: 64,
                            showGrid: false,
                            showLabels: false,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppConfig.itemSpacing),
                      Expanded(
                        child: HealthCard(
                          title: 'SpO2',
                          value: latest.spo2 != null
                              ? latest.spo2!.toStringAsFixed(1)
                              : '--',
                          unit: '%',
                          icon: Icons.air_rounded,
                          accentColor: AppConfig.oxygenColor,
                          isDemo: latest.isDemo,
                          subtitle: 'Blood oxygen',
                          footer: Center(
                            child: SizedBox(
                              height: 64,
                              width: 64,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  CircularProgressIndicator(
                                    value: ((latest.spo2 ?? 0) / 100).clamp(0.0, 1.0),
                                    strokeWidth: 6,
                                    backgroundColor:
                                        AppConfig.oxygenColor.withValues(alpha: 0.15),
                                    valueColor: const AlwaysStoppedAnimation(
                                      AppConfig.oxygenColor,
                                    ),
                                  ),
                                  Text(
                                    '${(latest.spo2 ?? 0).toInt()}%',
                                    style: theme.textTheme.labelMedium,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppConfig.itemSpacing),

                  // Optional Blood Pressure Card (shown only when available)
                  if (latest.hasBloodPressure) ...[
                    HealthCard(
                      title: 'Blood Pressure',
                      value: '${latest.systolicBP}/${latest.diastolicBP}',
                      unit: 'mmHg',
                      icon: Icons.speed_rounded,
                      accentColor: AppConfig.bpColor,
                      isDemo: latest.isDemo,
                      subtitle: 'Systolic ${latest.systolicBP} • Diastolic ${latest.diastolicBP}',
                    ),
                    const SizedBox(height: AppConfig.itemSpacing),
                  ],

                  // Optional Body Temperature Card (shown only when available)
                  if (latest.hasTemperature)
                    HealthCard(
                      title: 'Body Temperature',
                      value: latest.temperature!.toStringAsFixed(1),
                      unit: '°C',
                      icon: Icons.thermostat_rounded,
                      accentColor: AppConfig.temperatureColor,
                      isDemo: latest.isDemo,
                      subtitle: 'Skin / core wearable sensor',
                    ),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }

  String _syncStatusText() {
    if (service.lastSyncTime == null) return 'Not synced yet';
    return 'Last sync ${DateFormat('HH:mm:ss').format(service.lastSyncTime!)}';
  }

  String _trendLabel(List<double?> values) {
    final valid = values.whereType<double>().toList();
    if (valid.length < 2) return 'Stable';
    final diff = valid.first - valid[1];
    if (diff > 2) return '+${diff.toInt()} bpm';
    if (diff < -2) return '${diff.toInt()} bpm';
    return 'Stable';
  }
}

class _ConnectionBadge extends StatelessWidget {
  final bool isConnected;
  final bool isMock;

  const _ConnectionBadge({required this.isConnected, required this.isMock});

  @override
  Widget build(BuildContext context) {
    final color = isMock
        ? AppConfig.warningColor
        : (isConnected ? AppConfig.oxygenColor : AppConfig.heartColor);
    final label = isMock ? 'DEMO' : (isConnected ? 'LIVE' : 'OFFLINE');

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 14),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorBanner({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppConfig.heartColor.withValues(alpha: 0.12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(Icons.error_outline_rounded, color: AppConfig.heartColor),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: AppConfig.heartColor, fontSize: 13),
              ),
            ),
            TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

class _EmptyDashboard extends StatelessWidget {
  final VoidCallback onRefresh;

  const _EmptyDashboard({required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 64),
      child: Column(
        children: [
          const Icon(Icons.watch_off_rounded, size: 52, color: AppConfig.darkSecondaryText),
          const SizedBox(height: 12),
          Text('No health readings yet', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(
            'Pull down or tap refresh to sync with your wearable.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Sync Now'),
          ),
        ],
      ),
    );
  }
}
