import 'package:flutter/material.dart';

enum AlertSeverity { normal, warning, critical }

enum AlertType {
  heartRateHigh,
  heartRateLow,
  spo2Low,
  bpHigh,
  tempHigh,
}

class HealthAlert {
  final String id;
  final String title;
  final String message;
  final String actionHint;
  final AlertSeverity severity;
  final AlertType type;
  final String metricValue;
  final DateTime timestamp;
  final bool isDemoTrigger;
  final bool isAcknowledged;

  const HealthAlert({
    required this.id,
    required this.title,
    required this.message,
    required this.actionHint,
    required this.severity,
    required this.type,
    required this.metricValue,
    required this.timestamp,
    this.isDemoTrigger = false,
    this.isAcknowledged = false,
  });

  HealthAlert copyWith({bool? isAcknowledged}) {
    return HealthAlert(
      id: id,
      title: title,
      message: message,
      actionHint: actionHint,
      severity: severity,
      type: type,
      metricValue: metricValue,
      timestamp: timestamp,
      isDemoTrigger: isDemoTrigger,
      isAcknowledged: isAcknowledged ?? this.isAcknowledged,
    );
  }

  Color get color {
    switch (severity) {
      case AlertSeverity.critical:
        return const Color(0xFFFF4D6D);
      case AlertSeverity.warning:
        return const Color(0xFFFBBF24);
      case AlertSeverity.normal:
        return const Color(0xFF34D399);
    }
  }
}
