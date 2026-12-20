// Owner: Louis | FR: FR-01..07

import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/theme/editorial_theme.dart';
import 'package:budget_bites/core/widgets/profile_avatar.dart';
import 'package:flutter/material.dart';

class SmartBitesAppBar extends StatelessWidget implements PreferredSizeWidget {
  const SmartBitesAppBar({
    super.key,
    this.subtitle = '',
    this.streakDays = 0,
    this.onNotificationTap,
    this.onProfileTap,
    this.onStreakTap,
    this.onLogout,
    this.height = 64,
    this.avatarAsset = '',
  });
  final String subtitle;
  final int streakDays;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onProfileTap;
  final VoidCallback? onStreakTap;
  final VoidCallback? onLogout;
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
              // Bagian Kiri: Judul tab aktif (tanpa duplikasi "SmartBites" & logo menumpuk)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: AppConstants.spaceSm),
                  child: Text(
                    subtitle.trim().isEmpty ? AppConstants.appName : subtitle,
                    style: colors.heading().copyWith(color: colors.green),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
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

                  // Tombol Keluar (opsional, ditampilkan di tab Profil)
                  if (onLogout != null)
                    IconButton(
                      tooltip: 'Keluar',
                      icon: const Icon(Icons.logout_rounded),
                      color: colorScheme.onSurfaceVariant,
                      onPressed: onLogout,
                    ),

                  // Avatar Profil (Touch target >= 48dp)
                  if (onProfileTap != null)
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
