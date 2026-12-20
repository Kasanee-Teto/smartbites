// Owner: Louis | FR: FR-36, FR-38, FR-40
// Design reference: stitch_smartbites_meal_budget_planner/smartbites_beranda/code.html

import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:flutter/material.dart';

/// Kartu ringkasan konsistensi harian (StreakCard).
///
/// Menampilkan tepat satu ikon api Material di dalam avatar, jumlah hari
/// beruntun, level milestone, dan status jeda aman (streak freeze FR-40)
/// tanpa emoji dekoratif atau bahasa menyalahkan.
class StreakCard extends StatelessWidget {
  const StreakCard({
    required this.streak,
    required this.level,
    required this.nextTarget,
    required this.progress,
    this.onTap,
    this.isLoggedToday = true,
    this.isBroken = false,
    this.freezeActive = false,
    this.freezeAvailable = false,
    this.compact = false,
    super.key,
  });

  final int streak;
  final int level;
  final int nextTarget;
  final int progress;
  final VoidCallback? onTap;
  final bool isLoggedToday;
  final bool isBroken;
  final bool freezeActive;
  final bool freezeAvailable;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasStreak = streak > 0;

    final String subtitle;
    if (!hasStreak) {
      subtitle = isBroken
          ? 'Streak-mu istirahat dulu. Yuk mulai lagi!'
          : 'Mulai streak pertamamu hari ini!';
    } else if (freezeActive && !isLoggedToday) {
      subtitle = 'Jeda aman aktif. Catat 1 aktivitas hari ini agar lanjut!';
    } else if (!isLoggedToday) {
      subtitle = 'Catat satu hal hari ini untuk menjaga streak';
    } else {
      subtitle = 'Pertahankan kebiasaan sehat dan hematmu!';
    }

    final titleText = hasStreak
        ? '$streak Hari Beruntun'
        : 'Mulai Beruntun Pertamamu!';

    final padding = compact ? 12.0 : AppConstants.spaceMd;

    return Semantics(
      label:
          '$titleText, Level $level. $subtitle'
          '${freezeActive ? ' Jeda aman aktif.' : ''}',
      button: onTap != null,
      excludeSemantics: true,
      child: Card(
        elevation: 0,
        color: colorScheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          side: BorderSide(color: colorScheme.outlineVariant.withAlpha(80)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppConstants.minTouchTarget,
            ),
            child: Padding(
              padding: EdgeInsets.all(padding),
              child: Row(
                children: [
                  Container(
                    width: compact ? 44 : 48,
                    height: compact ? 44 : 48,
                    decoration: BoxDecoration(
                      color: hasStreak
                          ? colorScheme.secondaryFixed
                          : colorScheme.surfaceContainerHigh,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.local_fire_department_rounded,
                      color: hasStreak
                          ? colorScheme.secondary
                          : colorScheme.onSurfaceVariant,
                      size: compact ? 24 : 26,
                    ),
                  ),
                  const SizedBox(width: AppConstants.spaceSm + 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            Text(
                              titleText,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurface,
                                letterSpacing: -0.2,
                              ),
                            ),
                            _InfoPill(
                              label: 'Level $level',
                              background: colorScheme.secondaryFixed,
                              foreground: colorScheme.onSecondaryFixed,
                            ),
                            if (freezeActive)
                              _InfoPill(
                                label: 'Jeda aman aktif',
                                icon: Icons.ac_unit_rounded,
                                background: colorScheme.tertiaryFixed,
                                foreground: colorScheme.onTertiaryFixed,
                              )
                            else if (hasStreak && freezeAvailable)
                              _InfoPill(
                                label: '1x Jeda aman',
                                icon: Icons.shield_outlined,
                                background: colorScheme.surfaceContainerHigh,
                                foreground: colorScheme.onSurfaceVariant,
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  if (onTap != null) ...[
                    const SizedBox(width: AppConstants.spaceSm),
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerLow,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({
    required this.label,
    required this.background,
    required this.foreground,
    this.icon,
  });

  final String label;
  final Color background;
  final Color foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppConstants.radiusFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: foreground),
            const SizedBox(width: 3),
          ],
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: foreground,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
