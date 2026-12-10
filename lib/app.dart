import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'core/app_config.dart';
import 'core/app_theme.dart';
import 'screens/alerts_screen.dart';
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
        final alertCount = widget.healthService.unacknowledgedAlertCount;
        final screens = [
          DashboardScreen(
            service: widget.healthService,
            onOpenAlerts: () => setState(() => _currentIndex = 2),
          ),
          AnalyticsScreen(service: widget.healthService),
          AlertsScreen(service: widget.healthService),
          HistoryScreen(service: widget.healthService),
          SettingsScreen(service: widget.healthService),
        ];

        return MaterialApp(
          title: AppConfig.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: widget.healthService.themeMode,
          home: LayoutBuilder(
            builder: (context, constraints) {
              final isDesktop = constraints.maxWidth >= 720;

              if (isDesktop) {
                return Scaffold(
                  body: Row(
                    children: [
                      NavigationRail(
                        selectedIndex: _currentIndex,
                        onDestinationSelected: (i) =>
                            setState(() => _currentIndex = i),
                        labelType: NavigationRailLabelType.all,
                        destinations: [
                          const NavigationRailDestination(
                            icon: Icon(LucideIcons.layoutDashboard),
                            label: Text('Dashboard'),
                          ),
                          const NavigationRailDestination(
                            icon: Icon(LucideIcons.activity),
                            label: Text('Analytics'),
                          ),
                          NavigationRailDestination(
                            icon: Badge(
                              isLabelVisible: alertCount > 0,
                              label: Text('$alertCount'),
                              child: const Icon(LucideIcons.bellRing),
                            ),
                            label: const Text('Alerts'),
                          ),
                          const NavigationRailDestination(
                            icon: Icon(LucideIcons.history),
                            label: Text('History'),
                          ),
                          const NavigationRailDestination(
                            icon: Icon(LucideIcons.settings),
                            label: Text('Settings'),
                          ),
                        ],
                      ),
                      const VerticalDivider(width: 1),
                      Expanded(
                        child: IndexedStack(
                          index: _currentIndex,
                          children: screens,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return Scaffold(
                body: IndexedStack(
                  index: _currentIndex,
                  children: screens,
                ),
                bottomNavigationBar: AppBottomNavigation(
                  currentIndex: _currentIndex,
                  alertCount: alertCount,
                  onTap: (index) => setState(() => _currentIndex = index),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
