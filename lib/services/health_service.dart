import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../core/app_config.dart';
import '../models/health_alert.dart';
import '../models/health_data.dart';

/// Manages health data retrieval (Mock & Live), SQLite local storage, and settings.
class HealthService extends ChangeNotifier {
  static const _keyDarkMode = 'is_dark_mode';
  static const _keyDataSource = 'data_source_mode';
  static const _keyApiBaseUrl = 'api_base_url';
  static const _keyDeviceId = 'device_id';
  static const _keyLastSync = 'last_sync_iso';
  static const _tableName = 'health_readings';
  static const _settingsTable = 'app_settings';

  Database? _db;
  bool _isDarkMode = true;
  DataSourceMode _dataSource = AppConfig.defaultDataSource;
  String _apiBaseUrl = AppConfig.defaultApiBaseUrl;
  String _deviceId = AppConfig.defaultDeviceId;
  DateTime? _lastSyncTime;
  bool _isLoading = false;
  bool _isConnected = false;
  String? _errorMessage;
  List<HealthData> _readings = [];
  HealthJsonFieldMap _fieldMap = HealthJsonFieldMap.standard;

  bool get isDarkMode => _isDarkMode;
  ThemeMode get themeMode => _isDarkMode ? ThemeMode.dark : ThemeMode.light;
  DataSourceMode get dataSource => _dataSource;
  bool get isMockMode => _dataSource == DataSourceMode.mock;
  String get apiBaseUrl => _apiBaseUrl;
  String get deviceId => _deviceId;
  DateTime? get lastSyncTime => _lastSyncTime;
  bool get isLoading => _isLoading;
  bool get isConnected => _isConnected;
  String? get errorMessage => _errorMessage;
  List<HealthData> get readings => List.unmodifiable(_readings);
  HealthData? get latestReading => _readings.isNotEmpty ? _readings.first : null;

  /// Initialize SQLite database, persisted settings, and load initial readings.
  Future<void> init() async {
    await _initDatabase();
    _isDarkMode = (await _getSetting(_keyDarkMode)) != 'false';
    final modeIndex = int.tryParse(await _getSetting(_keyDataSource) ?? '');
    if (modeIndex != null && modeIndex < DataSourceMode.values.length) {
      _dataSource = DataSourceMode.values[modeIndex];
    }
    _apiBaseUrl = await _getSetting(_keyApiBaseUrl) ?? AppConfig.defaultApiBaseUrl;
    _deviceId = await _getSetting(_keyDeviceId) ?? AppConfig.defaultDeviceId;
    final lastSyncIso = await _getSetting(_keyLastSync);
    if (lastSyncIso != null) {
      _lastSyncTime = DateTime.tryParse(lastSyncIso);
    }
    await refreshData();
  }

  Future<String?> _getSetting(String key) async {
    final db = _db;
    if (db == null) return null;
    final rows = await db.query(
      _settingsTable,
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> _setSetting(String key, String value) async {
    final db = _db;
    if (db == null) return;
    await db.insert(
      _settingsTable,
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'smart_health.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            userId TEXT,
            deviceId TEXT,
            timestamp TEXT NOT NULL,
            heartRate INTEGER,
            pulseRate INTEGER,
            spo2 REAL,
            systolicBP INTEGER,
            diastolicBP INTEGER,
            temperature REAL,
            isDemo INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE $_settingsTable (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
      },
    );
  }

  Future<void> _saveReadingsToDb(List<HealthData> items, {required bool isDemo}) async {
    final db = _db;
    if (db == null) return;
    final batch = db.batch();
    batch.delete(_tableName, where: 'isDemo = ?', whereArgs: [isDemo ? 1 : 0]);
    for (final item in items) {
      batch.insert(_tableName, {
        'userId': item.userId,
        'deviceId': item.deviceId,
        'timestamp': item.timestamp.toIso8601String(),
        'heartRate': item.heartRate,
        'pulseRate': item.pulseRate,
        'spo2': item.spo2,
        'systolicBP': item.systolicBP,
        'diastolicBP': item.diastolicBP,
        'temperature': item.temperature,
        'isDemo': item.isDemo ? 1 : 0,
      });
    }
    await batch.commit(noResult: true);
  }

  Future<List<HealthData>> _loadReadingsFromDb({required bool isDemo}) async {
    final db = _db;
    if (db == null) return [];
    final rows = await db.query(
      _tableName,
      where: 'isDemo = ?',
      whereArgs: [isDemo ? 1 : 0],
      orderBy: 'timestamp DESC',
    );
    return rows.map((row) {
      return HealthData(
        userId: row['userId'] as String?,
        deviceId: row['deviceId'] as String?,
        timestamp: DateTime.tryParse(row['timestamp'] as String? ?? '') ?? DateTime.now(),
        heartRate: row['heartRate'] as int?,
        pulseRate: row['pulseRate'] as int?,
        spo2: (row['spo2'] as num?)?.toDouble(),
        systolicBP: row['systolicBP'] as int?,
        diastolicBP: row['diastolicBP'] as int?,
        temperature: (row['temperature'] as num?)?.toDouble(),
        isDemo: (row['isDemo'] as int? ?? 0) == 1,
      );
    }).toList();
  }

  /// Update theme mode and persist.
  Future<void> setDarkMode(bool value) async {
    _isDarkMode = value;
    notifyListeners();
    await _setSetting(_keyDarkMode, value.toString());
  }

  /// Switch between Mock and Live modes and refresh data.
  Future<void> setDataSource(DataSourceMode mode) async {
    _dataSource = mode;
    notifyListeners();
    await _setSetting(_keyDataSource, mode.index.toString());
    await refreshData();
  }

  /// Update API base URL and persist.
  Future<void> setApiBaseUrl(String url) async {
    _apiBaseUrl = url.trim().isEmpty ? AppConfig.defaultApiBaseUrl : url.trim();
    notifyListeners();
    await _setSetting(_keyApiBaseUrl, _apiBaseUrl);
  }

  /// Update Device ID and persist.
  Future<void> setDeviceId(String id) async {
    _deviceId = id.trim().isEmpty ? AppConfig.defaultDeviceId : id.trim();
    notifyListeners();
    await _setSetting(_keyDeviceId, _deviceId);
  }

  /// Optional: override JSON field mapping for custom cloud API schemas.
  void setFieldMap(HealthJsonFieldMap map) {
    _fieldMap = map;
  }

  /// Fetch health readings from either SQLite-backed Mock generator or Live cloud API.
  Future<void> refreshData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (_dataSource == DataSourceMode.mock) {
        var cached = await _loadReadingsFromDb(isDemo: true);
        if (cached.isEmpty) {
          cached = _generateMockReadings();
          await _saveReadingsToDb(cached, isDemo: true);
        }
        _readings = cached;
        _isConnected = true;
      } else {
        final live = await _fetchLiveReadings();
        await _saveReadingsToDb(live, isDemo: false);
        _readings = live;
        _isConnected = true;
      }
      _lastSyncTime = DateTime.now();
      await _setSetting(_keyLastSync, _lastSyncTime!.toIso8601String());
    } catch (e) {
      _isConnected = false;
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      if (_dataSource == DataSourceMode.live) {
        _readings = await _loadReadingsFromDb(isDemo: false);
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<List<HealthData>> _fetchLiveReadings() async {
    final base = _apiBaseUrl.endsWith('/')
        ? _apiBaseUrl.substring(0, _apiBaseUrl.length - 1)
        : _apiBaseUrl;
    final uri = Uri.parse('$base${AppConfig.defaultReadingsEndpoint}')
        .replace(queryParameters: {'deviceId': _deviceId});

    final response = await http.get(uri).timeout(const Duration(seconds: 12));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Cloud API error (${response.statusCode})');
    }

    final decoded = jsonDecode(response.body);
    final List<dynamic> rawList;
    if (decoded is List) {
      rawList = decoded;
    } else if (decoded is Map<String, dynamic>) {
      if (decoded['data'] is List) {
        rawList = decoded['data'] as List<dynamic>;
      } else if (decoded['readings'] is List) {
        rawList = decoded['readings'] as List<dynamic>;
      } else {
        rawList = [decoded];
      }
    } else {
      throw Exception('Unexpected JSON format from cloud API');
    }

    final parsed = rawList
        .whereType<Map<String, dynamic>>()
        .map((item) => HealthData.fromJson(item, fieldMap: _fieldMap, isDemo: false))
        .toList();

    parsed.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return parsed;
  }

  List<HealthData> _generateMockReadings() {
    final now = DateTime.now();
    final random = Random(42);
    final list = <HealthData>[];

    for (int i = 0; i < 12; i++) {
      final ts = now.subtract(Duration(hours: i * 2));
      list.add(_buildMockPoint(ts, random, includeOptional: i % 2 == 0));
    }
    for (int day = 1; day <= 30; day++) {
      final morning = now.subtract(Duration(days: day, hours: 2));
      final evening = now.subtract(Duration(days: day, hours: 10));
      list.add(_buildMockPoint(morning, random, includeOptional: day % 2 == 0));
      list.add(_buildMockPoint(evening, random, includeOptional: day % 3 == 0));
    }

    list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return list;
  }

  HealthData _buildMockPoint(
    DateTime ts,
    Random random, {
    required bool includeOptional,
  }) {
    final hr = 64 + random.nextInt(28);
    final pulse = (hr + random.nextInt(5) - 2).clamp(55, 110);
    final spo2 = 96.0 + random.nextInt(4) + (random.nextBool() ? 0.5 : 0.0);

    return HealthData(
      userId: 'demo-user-01',
      deviceId: _deviceId,
      timestamp: ts,
      heartRate: hr,
      pulseRate: pulse,
      spo2: spo2.clamp(94.0, 100.0),
      systolicBP: includeOptional ? 114 + random.nextInt(14) : null,
      diastolicBP: includeOptional ? 72 + random.nextInt(10) : null,
      temperature: includeOptional
          ? double.parse((36.4 + random.nextDouble() * 0.8).toStringAsFixed(1))
          : null,
      isDemo: true,
    );
  }

  // ---------------------------------------------------------------------------
  // Warning & Demo Alert System
  // ---------------------------------------------------------------------------
  final List<HealthAlert> _alerts = [];

  List<HealthAlert> get alerts => List.unmodifiable(_alerts);

  List<HealthAlert> get activeAlerts =>
      _alerts.where((a) => !a.isAcknowledged).toList();

  int get unacknowledgedAlertCount => activeAlerts.length;

  AlertSeverity get overallStatus {
    if (activeAlerts.any((a) => a.severity == AlertSeverity.critical)) {
      return AlertSeverity.critical;
    }
    if (activeAlerts.any((a) => a.severity == AlertSeverity.warning)) {
      return AlertSeverity.warning;
    }
    return AlertSeverity.normal;
  }

  void acknowledgeAlert(String id) {
    final index = _alerts.indexWhere((a) => a.id == id);
    if (index != -1) {
      _alerts[index] = _alerts[index].copyWith(isAcknowledged: true);
      notifyListeners();
    }
  }

  void acknowledgeAllAlerts() {
    for (int i = 0; i < _alerts.length; i++) {
      _alerts[i] = _alerts[i].copyWith(isAcknowledged: true);
    }
    notifyListeners();
  }

  void clearDemoAlerts() {
    _alerts.removeWhere((a) => a.isDemoTrigger);
    notifyListeners();
  }

  /// User-friendly Demo Warning Trigger: injects a realistic abnormal reading
  /// and creates a clear, actionable [HealthAlert] for testing & demos.
  void triggerDemoAlert(AlertType type) {
    final now = DateTime.now();
    late final HealthData reading;
    late final HealthAlert alert;

    switch (type) {
      case AlertType.heartRateHigh:
        reading = HealthData(
          userId: 'demo-user-01',
          deviceId: _deviceId,
          timestamp: now,
          heartRate: 138,
          pulseRate: 136,
          spo2: 97.5,
          systolicBP: 128,
          diastolicBP: 82,
          temperature: 36.9,
          isDemo: true,
        );
        alert = HealthAlert(
          id: 'demo-hr-high-${now.millisecondsSinceEpoch}',
          title: 'High Heart Rate Detected',
          message: 'Resting heart rate spiked to 138 BPM (normal: 60–100 BPM).',
          actionHint: 'Sit down, rest for 5 minutes, and take slow deep breaths.',
          severity: AlertSeverity.critical,
          type: AlertType.heartRateHigh,
          metricValue: '138 BPM',
          timestamp: now,
          isDemoTrigger: true,
        );
        break;
      case AlertType.heartRateLow:
        reading = HealthData(
          userId: 'demo-user-01',
          deviceId: _deviceId,
          timestamp: now,
          heartRate: 44,
          pulseRate: 45,
          spo2: 96.5,
          systolicBP: 104,
          diastolicBP: 66,
          temperature: 36.4,
          isDemo: true,
        );
        alert = HealthAlert(
          id: 'demo-hr-low-${now.millisecondsSinceEpoch}',
          title: 'Low Heart Rate (Bradycardia)',
          message: 'Heart rate dropped to 44 BPM (normal: 60–100 BPM).',
          actionHint: 'Check if you feel dizzy or fatigued; consult a doctor if persistent.',
          severity: AlertSeverity.warning,
          type: AlertType.heartRateLow,
          metricValue: '44 BPM',
          timestamp: now,
          isDemoTrigger: true,
        );
        break;
      case AlertType.spo2Low:
        reading = HealthData(
          userId: 'demo-user-01',
          deviceId: _deviceId,
          timestamp: now,
          heartRate: 96,
          pulseRate: 95,
          spo2: 89.0,
          systolicBP: 120,
          diastolicBP: 78,
          temperature: 36.8,
          isDemo: true,
        );
        alert = HealthAlert(
          id: 'demo-spo2-low-${now.millisecondsSinceEpoch}',
          title: 'Low Blood Oxygen (SpO2)',
          message: 'Oxygen saturation fell to 89% (healthy: 95–100%).',
          actionHint: 'Move to fresh air, sit upright, and re-measure in 2 minutes.',
          severity: AlertSeverity.critical,
          type: AlertType.spo2Low,
          metricValue: '89%',
          timestamp: now,
          isDemoTrigger: true,
        );
        break;
      case AlertType.bpHigh:
        reading = HealthData(
          userId: 'demo-user-01',
          deviceId: _deviceId,
          timestamp: now,
          heartRate: 88,
          pulseRate: 88,
          spo2: 98.0,
          systolicBP: 158,
          diastolicBP: 98,
          temperature: 36.7,
          isDemo: true,
        );
        alert = HealthAlert(
          id: 'demo-bp-high-${now.millisecondsSinceEpoch}',
          title: 'Elevated Blood Pressure',
          message: 'Blood pressure measured 158/98 mmHg (normal: <120/80 mmHg).',
          actionHint: 'Avoid caffeine, rest quietly for 10 minutes, and re-check.',
          severity: AlertSeverity.warning,
          type: AlertType.bpHigh,
          metricValue: '158/98 mmHg',
          timestamp: now,
          isDemoTrigger: true,
        );
        break;
      case AlertType.tempHigh:
        reading = HealthData(
          userId: 'demo-user-01',
          deviceId: _deviceId,
          timestamp: now,
          heartRate: 98,
          pulseRate: 97,
          spo2: 97.2,
          systolicBP: 122,
          diastolicBP: 79,
          temperature: 38.6,
          isDemo: true,
        );
        alert = HealthAlert(
          id: 'demo-temp-high-${now.millisecondsSinceEpoch}',
          title: 'Fever / High Temperature',
          message: 'Body temperature reached 38.6 °C (normal: 36.1–37.2 °C).',
          actionHint: 'Stay hydrated, rest, and monitor temperature every 30 minutes.',
          severity: AlertSeverity.warning,
          type: AlertType.tempHigh,
          metricValue: '38.6 °C',
          timestamp: now,
          isDemoTrigger: true,
        );
        break;
    }

    _readings.insert(0, reading);
    _alerts.insert(0, alert);
    notifyListeners();
  }
}
