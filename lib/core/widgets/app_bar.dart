// Owner: Louis | FR: FR-01..07

import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/theme/editorial_theme.dart';
import 'package:budget_bites/core/widgets/app_logo.dart';
import 'package:budget_bites/core/widgets/profile_avatar.dart';
import 'package:flutter/material.dart';

class SmartBitesAppBar extends StatelessWidget implements PreferredSizeWidget {
  const SmartBitesAppBar({
    super.key,
    this.subtitle = 'Beranda',
    this.streakDays = 7,
    this.onNotificationTap,
    this.onProfileTap,
    this.onStreakTap,
    this.height = 64,
    this.avatarAsset = '',
  });
  final String subtitle;
  final int streakDays;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onProfileTap;
  final VoidCallback? onStreakTap;
  final double height;
  final String avatarAsset;

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = EditorialTheme.of(context);

    return ColoredBox(
      color: colors.background,
      child: SafeArea(
        bottom: false,
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceSm),
          decoration: BoxDecoration(
            color: colors.background,
            border: Border(
              bottom: BorderSide(
                color: colorScheme.outlineVariant.withAlpha(50),
              ),
            ),
          ),
          child: Row(
            children: [
              // Bagian Kiri: Logo + Nama Aplikasi + Subtitle
              Expanded(
                child: Row(
                  children: [
                    const AppLogo(size: 32),
                    const SizedBox(width: AppConstants.spaceSm),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppConstants.appName,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: colors.green,
                              fontWeight: FontWeight.w800,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            subtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: AppConstants.spaceXs),

              // Bagian Kanan: Lencana Streak + Notifikasi + Avatar Profil
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Lencana Streak
                  if (onStreakTap != null)
                    Tooltip(
                      message: 'Pencapaian, $streakDays hari beruntun',
                      child: InkWell(
                        onTap: onStreakTap,
                        borderRadius: BorderRadius.circular(
                          AppConstants.radiusFull,
                        ),
                        child: Container(
                          constraints: const BoxConstraints(
                            minHeight: 48,
                            minWidth: 48,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.secondaryContainer.withAlpha(60),
                            borderRadius: BorderRadius.circular(
                              AppConstants.radiusFull,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.local_fire_department,
                                size: 16,
                                color: colorScheme.secondary,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                '$streakDays',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: colorScheme.secondary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  // Tombol Notifikasi (Touch target >= 48dp)
                  if (onNotificationTap != null)
                    IconButton(
                      tooltip: 'Pengingat hidrasi',
                      icon: const Icon(Icons.notifications_outlined),
                      color: colorScheme.onSurfaceVariant,
                      onPressed: onNotificationTap,
                    ),

                  // Avatar Profil (Touch target >= 48dp)
                  Tooltip(
                    message: 'Buka profil',
                    child: InkWell(
                      onTap: onProfileTap,
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusFull,
                      ),
                      child: SizedBox.square(
                        dimension: 48,
                        child: Center(
                          child: ProfileAvatar(
                            assetPath: avatarAsset,
                            diameter: 28,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
