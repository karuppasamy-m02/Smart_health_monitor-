import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Modern bottom navigation bar for mobile screens.
class AppBottomNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final int alertCount;

  const AppBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.alertCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        border: Border(
          top: BorderSide(color: theme.dividerColor, width: 1),
        ),
      ),
      child: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: onTap,
        backgroundColor: Colors.transparent,
        elevation: 0,
        indicatorColor: theme.colorScheme.primary.withValues(
          alpha: isDark ? 0.18 : 0.12,
        ),
        destinations: [
          const NavigationDestination(
            icon: Icon(LucideIcons.layoutDashboard, size: 20),
            label: 'Dashboard',
          ),
          const NavigationDestination(
            icon: Icon(LucideIcons.activity, size: 20),
            label: 'Analytics',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: alertCount > 0,
              label: Text('$alertCount'),
              child: const Icon(LucideIcons.bellRing, size: 20),
            ),
            label: 'Alerts',
          ),
          const NavigationDestination(
            icon: Icon(LucideIcons.history, size: 20),
            label: 'History',
          ),
          const NavigationDestination(
            icon: Icon(LucideIcons.settings, size: 20),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
