import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/health_alert.dart';
import '../services/health_service.dart';

/// User-friendly active warning banner with one-tap acknowledge.
class ActiveAlertBanner extends StatelessWidget {
  final HealthAlert alert;
  final int totalActive;
  final VoidCallback onAcknowledge;
  final VoidCallback onAcknowledgeAll;

  const ActiveAlertBanner({
    super.key,
    required this.alert,
    required this.totalActive,
    required this.onAcknowledge,
    required this.onAcknowledgeAll,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isCritical = alert.severity == AlertSeverity.critical;
    final color = alert.color;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: 0.18),
            color.withValues(alpha: 0.06),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.55), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isCritical
                      ? LucideIcons.triangleAlert
                      : LucideIcons.circleAlert,
                  color: color,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            isCritical ? 'CRITICAL' : 'WARNING',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        if (alert.isDemoTrigger) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: theme.dividerColor),
                            ),
                            child: Text(
                              'DEMO',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                        const Spacer(),
                        Text(
                          alert.metricValue,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: color,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      alert.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            alert.message,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.textTheme.bodyLarge?.color,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(LucideIcons.heartHandshake, size: 16, color: color),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    alert.actionHint,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (totalActive > 1)
                TextButton.icon(
                  onPressed: onAcknowledgeAll,
                  icon: const Icon(LucideIcons.checkCheck, size: 16),
                  label: Text('Dismiss All ($totalActive)'),
                ),
              const Spacer(),
              FilledButton.tonalIcon(
                onPressed: onAcknowledge,
                icon: const Icon(LucideIcons.check, size: 16),
                label: const Text('Acknowledge'),
                style: FilledButton.styleFrom(
                  backgroundColor: color.withValues(alpha: 0.2),
                  foregroundColor: color,
                ),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 280.ms).slideY(begin: -0.08, end: 0);
  }
}

/// Opens a user-friendly bottom sheet for triggering demo health warnings.
void showDemoWarningSheet(BuildContext context, HealthService service) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) {
      final theme = Theme.of(ctx);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      LucideIcons.bellRing,
                      color: theme.colorScheme.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Demo Warning Triggers',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Simulate real-time health alerts with 1 tap',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _DemoTriggerTile(
                icon: LucideIcons.heartPulse,
                color: const Color(0xFFFF4D6D),
                title: 'High Heart Rate Spike',
                subtitle: 'Simulates 138 BPM (Critical)',
                onTap: () {
                  service.triggerDemoAlert(AlertType.heartRateHigh);
                  Navigator.pop(ctx);
                },
              ),
              _DemoTriggerTile(
                icon: LucideIcons.activity,
                color: const Color(0xFFFBBF24),
                title: 'Low Heart Rate (Bradycardia)',
                subtitle: 'Simulates 44 BPM (Warning)',
                onTap: () {
                  service.triggerDemoAlert(AlertType.heartRateLow);
                  Navigator.pop(ctx);
                },
              ),
              _DemoTriggerTile(
                icon: LucideIcons.wind,
                color: const Color(0xFFFF4D6D),
                title: 'Low Blood Oxygen (SpO2)',
                subtitle: 'Simulates 89% SpO2 (Critical)',
                onTap: () {
                  service.triggerDemoAlert(AlertType.spo2Low);
                  Navigator.pop(ctx);
                },
              ),
              _DemoTriggerTile(
                icon: LucideIcons.gauge,
                color: const Color(0xFFA78BFA),
                title: 'Elevated Blood Pressure',
                subtitle: 'Simulates 158/98 mmHg (Warning)',
                onTap: () {
                  service.triggerDemoAlert(AlertType.bpHigh);
                  Navigator.pop(ctx);
                },
              ),
              _DemoTriggerTile(
                icon: LucideIcons.thermometer,
                color: const Color(0xFFFB923C),
                title: 'Fever / High Temperature',
                subtitle: 'Simulates 38.6 °C (Warning)',
                onTap: () {
                  service.triggerDemoAlert(AlertType.tempHigh);
                  Navigator.pop(ctx);
                },
              ),
              if (service.alerts.any((a) => a.isDemoTrigger)) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      service.clearDemoAlerts();
                      Navigator.pop(ctx);
                    },
                    icon: const Icon(LucideIcons.trash2, size: 16),
                    label: const Text('Clear All Demo Alerts'),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

class _DemoTriggerTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _DemoTriggerTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(subtitle, style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
              Icon(
                LucideIcons.zap,
                size: 18,
                color: color,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
