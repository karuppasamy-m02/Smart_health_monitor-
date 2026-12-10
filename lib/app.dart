import 'package:flutter/material.dart';
import 'core/app_config.dart';
import 'core/app_theme.dart';
import 'screens/analytics_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/history_screen.dart';
import 'screens/settings_screen.dart';
import 'services/health_service.dart';
import 'widgets/bottom_navigation.dart';

class SmartHealthApp extends StatefulWidget {
  final HealthService healthService;

  const SmartHealthApp({super.key, required this.healthService});

  @override
  State<SmartHealthApp> createState() => _SmartHealthAppState();
}

class _SmartHealthAppState extends State<SmartHealthApp> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.healthService,
      builder: (context, _) {
        final screens = [
          DashboardScreen(service: widget.healthService),
          AnalyticsScreen(service: widget.healthService),
          HistoryScreen(service: widget.healthService),
          SettingsScreen(service: widget.healthService),
        ];

        return MaterialApp(
          title: AppConfig.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: widget.healthService.themeMode,
          home: Scaffold(
            body: IndexedStack(
              index: _currentIndex,
              children: screens,
            ),
            bottomNavigationBar: AppBottomNavigation(
              currentIndex: _currentIndex,
              alertCount: widget.healthService.unacknowledgedAlertCount,
              onTap: (index) => setState(() => _currentIndex = index),
            ),
          ),
        );
      },
    );
  }
}
