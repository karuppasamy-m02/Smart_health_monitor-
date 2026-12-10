import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../core/app_config.dart';

/// Animated circular Health Score ring for the Dashboard hero card.
class HealthScoreRing extends StatelessWidget {
  final int score;
  final double size;

  const HealthScoreRing({
    super.key,
    required this.score,
    this.size = 76,
  });

  Color get _ringColor {
    if (score >= 85) return AppConfig.statusNormal;
    if (score >= 65) return AppConfig.statusWarning;
    return AppConfig.statusCritical;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = (score.clamp(0, 100)) / 100.0;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: progress),
              duration: 600.ms,
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                return CircularProgressIndicator(
                  value: value,
                  strokeWidth: 7,
                  strokeCap: StrokeCap.round,
                  backgroundColor: _ringColor.withValues(alpha: 0.16),
                  valueColor: AlwaysStoppedAnimation<Color>(_ringColor),
                );
              },
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$score',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: _ringColor,
                  height: 1.0,
                ),
              ),
              Text(
                'SCORE',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontSize: 9,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Friendly empty state with icon, title, subtitle, and optional action.
class EmptyStateView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  const EmptyStateView({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConfig.space32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: theme.colorScheme.primary),
            ),
            const SizedBox(height: AppConfig.space16),
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppConfig.space8),
            Text(
              subtitle,
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[
              const SizedBox(height: AppConfig.space16),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Smooth loading skeleton placeholder.
class LoadingSkeletonCard extends StatelessWidget {
  final double height;

  const LoadingSkeletonCard({super.key, this.height = 110});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(AppConfig.borderRadius),
        border: Border.all(color: theme.dividerColor),
      ),
    )
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .shimmer(duration: 1100.ms, color: theme.dividerColor.withValues(alpha: 0.35));
  }
}
