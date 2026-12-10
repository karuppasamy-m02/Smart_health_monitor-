import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/app_config.dart';
import '../models/health_alert.dart';
import '../services/health_service.dart';
import '../widgets/alert_banner.dart';
import '../widgets/status_views.dart';

class AlertsScreen extends StatelessWidget {
  final HealthService service;

  const AlertsScreen({super.key, required this.service});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final alerts = service.alerts;
    final activeCount = service.unacknowledgedAlertCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Health Alerts'),
        actions: [
          if (activeCount > 0)
            TextButton.icon(
              onPressed: service.acknowledgeAllAlerts,
              icon: const Icon(LucideIcons.checkCheck, size: 16),
              label: const Text('Acknowledge All'),
            ),
          IconButton(
            onPressed: () => showDemoWarningSheet(context, service),
            tooltip: 'Demo Warning Triggers',
            icon: const Icon(LucideIcons.bellRing, size: 20),
          ),
        ],
      ),
      body: alerts.isEmpty
          ? EmptyStateView(
              icon: LucideIcons.shieldCheck,
              title: 'All Vitals Normal',
              subtitle:
                  'No health warnings or critical alerts have been triggered. You can test a demo alert anytime.',
              action: FilledButton.icon(
                onPressed: () => showDemoWarningSheet(context, service),
                icon: const Icon(LucideIcons.zap, size: 16),
                label: const Text('Test Demo Alert'),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AppConfig.pagePadding),
              itemCount: alerts.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppConfig.space12),
              itemBuilder: (context, index) {
                final alert = alerts[index];
                final color = alert.color;
                final isCritical = alert.severity == AlertSeverity.critical;

                return Container(
                  padding: const EdgeInsets.all(AppConfig.cardPadding),
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius:
                        BorderRadius.circular(AppConfig.borderRadius),
                    border: Border.all(
                      color: alert.isAcknowledged
                          ? theme.dividerColor
                          : color.withValues(alpha: 0.6),
                      width: alert.isAcknowledged ? 1 : 1.4,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              isCritical
                                  ? LucideIcons.triangleAlert
                                  : LucideIcons.circleAlert,
                              color: color,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  alert.title,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  DateFormat('MMM d, h:mm a')
                                      .format(alert.timestamp),
                                  style: theme.textTheme.bodyMedium
                                      ?.copyWith(fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              alert.metricValue,
                              style: TextStyle(
                                color: color,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(alert.message, style: theme.textTheme.bodyLarge),
                      const SizedBox(height: 8),
                      Text(
                        'Tip: ${alert.actionHint}',
                        style: theme.textTheme.bodyMedium,
                      ),
                      if (!alert.isAcknowledged) ...[
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.tonalIcon(
                            onPressed: () => service.acknowledgeAlert(alert.id),
                            icon: const Icon(LucideIcons.check, size: 16),
                            label: const Text('Acknowledge'),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
    );
  }
}
