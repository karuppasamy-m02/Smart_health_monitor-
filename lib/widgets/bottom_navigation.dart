import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Modern bottom navigation bar for the 4 primary screens.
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
          NavigationDestination(
            icon: Badge(
              isLabelVisible: alertCount > 0,
              label: Text('$alertCount'),
              child: const Icon(LucideIcons.layoutDashboard, size: 22),
            ),
            selectedIcon: Badge(
              isLabelVisible: alertCount > 0,
              label: Text('$alertCount'),
              child: Icon(
                LucideIcons.layoutDashboard,
                size: 22,
                color: theme.colorScheme.primary,
              ),
            ),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: const Icon(LucideIcons.activity, size: 22),
            selectedIcon: Icon(
              LucideIcons.activity,
              size: 22,
              color: theme.colorScheme.primary,
            ),
            label: 'Analytics',
          ),
          NavigationDestination(
            icon: const Icon(LucideIcons.history, size: 22),
            selectedIcon: Icon(
              LucideIcons.history,
              size: 22,
              color: theme.colorScheme.primary,
            ),
            label: 'History',
          ),
          NavigationDestination(
            icon: const Icon(LucideIcons.settings, size: 22),
            selectedIcon: Icon(
              LucideIcons.settings,
              size: 22,
              color: theme.colorScheme.primary,
            ),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
