/// Editable JSON key mapping for adapting any cloud API payload
/// into [HealthData] without modifying UI code.
class HealthJsonFieldMap {
  final String userId;
  final String deviceId;
  final String timestamp;
  final String heartRate;
  final String pulseRate;
  final String spo2;
  final String systolicBP;
  final String diastolicBP;
  final String temperature;

  const HealthJsonFieldMap({
    this.userId = 'userId',
    this.deviceId = 'deviceId',
    this.timestamp = 'timestamp',
    this.heartRate = 'heartRate',
    this.pulseRate = 'pulseRate',
    this.spo2 = 'spo2',
    this.systolicBP = 'systolicBP',
    this.diastolicBP = 'diastolicBP',
    this.temperature = 'temperature',
  });

  static const HealthJsonFieldMap standard = HealthJsonFieldMap();
}

/// Unified, null-safe wearable health reading model.
class HealthData {
  final String? userId;
  final String? deviceId;
  final DateTime timestamp;
  final int? heartRate;
  final int? pulseRate;
  final double? spo2;
  final int? systolicBP;
  final int? diastolicBP;
  final double? temperature;
  final bool isDemo;
  final Map<String, dynamic> extras;

  const HealthData({
    this.userId,
    this.deviceId,
    required this.timestamp,
    this.heartRate,
    this.pulseRate,
    this.spo2,
    this.systolicBP,
    this.diastolicBP,
    this.temperature,
    this.isDemo = false,
    this.extras = const {},
  });

  bool get hasBloodPressure => systolicBP != null && diastolicBP != null;
  bool get hasTemperature => temperature != null;

  factory HealthData.fromJson(
    Map<String, dynamic> json, {
    HealthJsonFieldMap fieldMap = HealthJsonFieldMap.standard,
    bool isDemo = false,
  }) {
    final knownKeys = {
      fieldMap.userId,
      fieldMap.deviceId,
      fieldMap.timestamp,
      fieldMap.heartRate,
      fieldMap.pulseRate,
      fieldMap.spo2,
      fieldMap.systolicBP,
      fieldMap.diastolicBP,
      fieldMap.temperature,
    };

    final extraFields = <String, dynamic>{};
    for (final entry in json.entries) {
      if (!knownKeys.contains(entry.key)) {
        extraFields[entry.key] = entry.value;
      }
    }

    return HealthData(
      userId: json[fieldMap.userId]?.toString(),
      deviceId: json[fieldMap.deviceId]?.toString(),
      timestamp: _parseTimestamp(json[fieldMap.timestamp]),
      heartRate: _parseInt(json[fieldMap.heartRate]),
      pulseRate: _parseInt(json[fieldMap.pulseRate]),
      spo2: _parseDouble(json[fieldMap.spo2]),
      systolicBP: _parseInt(json[fieldMap.systolicBP]),
      diastolicBP: _parseInt(json[fieldMap.diastolicBP]),
      temperature: _parseDouble(json[fieldMap.temperature]),
      isDemo: isDemo,
      extras: extraFields,
    );
  }

  Map<String, dynamic> toJson({
    HealthJsonFieldMap fieldMap = HealthJsonFieldMap.standard,
  }) {
    return {
      if (userId != null) fieldMap.userId: userId,
      if (deviceId != null) fieldMap.deviceId: deviceId,
      fieldMap.timestamp: timestamp.toIso8601String(),
      if (heartRate != null) fieldMap.heartRate: heartRate,
      if (pulseRate != null) fieldMap.pulseRate: pulseRate,
      if (spo2 != null) fieldMap.spo2: spo2,
      if (systolicBP != null) fieldMap.systolicBP: systolicBP,
      if (diastolicBP != null) fieldMap.diastolicBP: diastolicBP,
      if (temperature != null) fieldMap.temperature: temperature,
      ...extras,
    };
  }

  static DateTime _parseTimestamp(dynamic value) {
    if (value is DateTime) return value;
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(
        value > 1000000000000 ? value : value * 1000,
      );
    }
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.now();
    }
    return DateTime.now();
  }

  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }
}
