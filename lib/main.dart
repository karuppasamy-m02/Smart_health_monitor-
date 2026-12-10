import 'package:flutter/material.dart';
import 'app.dart';
import 'services/health_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final healthService = HealthService();
  await healthService.init();
  runApp(SmartHealthApp(healthService: healthService));
}
