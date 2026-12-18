// Owner: Edbert | FR: FR-37, FR-38

import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/widgets/asset_image.dart';
import 'package:budget_bites/core/widgets/status_badge.dart';
import 'package:budget_bites/features/achievements/logic/badge_rules.dart';
import 'package:budget_bites/features/achievements/models/achievement.dart';
import 'package:flutter/material.dart';

class BadgeTile extends StatelessWidget {
  const BadgeTile({required this.achievement, super.key, this.onTap});

  final Achievement achievement;
  final VoidCallback? onTap;

  double get _progressValue {
    if (achievement.target <= 0) return 0;
    return (achievement.progress / achievement.target).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final unlocked = achievement.isUnlocked;

    final semanticsLabel = unlocked
        ? '${achievement.title}, terbuka'
        : '${achievement.title}, terkunci, progres '
              '${achievement.progress} dari ${achievement.target}';

    return Semantics(
      label: semanticsLabel,
      excludeSemantics: true,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppConstants.spaceSm + 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: unlocked
                            ? colorScheme.secondaryContainer.withAlpha(60)
                            : colorScheme.surfaceContainerHighest,
                      ),
                    ),
                    Opacity(
                      opacity: unlocked ? 1 : 0.4,
                      child: AssetImageWithFallback(
                        assetPath: achievement.iconAsset,
                        fallbackIcon: BadgeRules.iconFor(achievement.id),
                        width: 64,
                        height: 64,
                        borderRadius: BorderRadius.circular(32),
                      ),
                    ),
                    if (!unlocked)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: CircleAvatar(
                          radius: 12,
                          backgroundColor: colorScheme.surface,
                          child: Icon(
                            Icons.lock_outline,
                            size: 14,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppConstants.spaceSm),
                Text(
                  achievement.title,
                  style: theme.textTheme.titleMedium,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppConstants.spaceXs),
                Text(
                  achievement.description,
                  style: theme.textTheme.bodySmall,
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppConstants.spaceSm),
                if (unlocked)
                  const StatusBadge(
                    label: 'Terbuka',
                    icon: Icons.check_circle_outline,
                    type: StatusBadgeType.success,
                  )
                else ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(
                      AppConstants.radiusFull,
                    ),
                    child: LinearProgressIndicator(
                      value: _progressValue,
                      minHeight: 8,
                    ),
                  ),
                  const SizedBox(height: AppConstants.spaceXs),
                  Text(
                    '${achievement.progress} / ${achievement.target}',
                    style: theme.textTheme.labelMedium,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Dialog perayaan ringan saat satu atau lebih badge baru terbuka (FR-39).
Future<void> showBadgeCelebrationDialog(
  BuildContext context,
  List<Achievement> unlockedBadges, {
  VoidCallback? onViewAchievements,
}) {
  if (unlockedBadges.isEmpty) return Future<void>.value();
  final theme = Theme.of(context);
  final colorScheme = theme.colorScheme;
  final titleText = unlockedBadges.length == 1
      ? 'Lencana Baru Terbuka!'
      : '${unlockedBadges.length} Lencana Baru Terbuka!';

  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colorScheme.secondaryContainer,
        ),
        child: Icon(
          Icons.emoji_events_outlined,
          size: 32,
          color: colorScheme.onSecondaryContainer,
        ),
      ),
      title: Text(titleText, textAlign: TextAlign.center),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Kerja bagus! Kebiasaan sehat dan hematmu membawa pencapaian baru.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppConstants.spaceMd),
              for (final badge in unlockedBadges)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppConstants.spaceSm),
                  child: Container(
                    padding: const EdgeInsets.all(AppConstants.spaceSm),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusMd,
                      ),
                    ),
                    child: Row(
                      children: [
                        AssetImageWithFallback(
                          assetPath: badge.iconAsset,
                          fallbackIcon: BadgeRules.iconFor(badge.id),
                          width: 40,
                          height: 40,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        const SizedBox(width: AppConstants.spaceSm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                badge.title,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                badge.description,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        if (onViewAchievements != null)
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              onViewAchievements();
            },
            child: const Text('Lihat Pencapaian'),
          ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Tutup'),
        ),
      ],
    ),
  );
}
