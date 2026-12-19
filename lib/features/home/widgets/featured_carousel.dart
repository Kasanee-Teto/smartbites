import 'package:budget_bites/core/theme/editorial_theme.dart';
import 'package:budget_bites/core/widgets/asset_image.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

class FeaturedCarousel extends StatelessWidget {
  const FeaturedCarousel({
    required this.mealImage,
    this.streakDays = 0,
    this.onOpenCollection,
    this.onOpenNutritionGoals,
    this.onOpenAchievements,
    super.key,
  });
  final String mealImage;
  final int streakDays;
  final VoidCallback? onOpenCollection;
  final VoidCallback? onOpenNutritionGoals;
  final VoidCallback? onOpenAchievements;

  @override
  Widget build(BuildContext context) {
    final features = [
      (
        title: 'Menu Pilihan',
        subtitle: 'Ide menu untuk hari ini.',
        action: 'Lihat koleksi',
        image: mealImage,
        color: const Color(0xFF17676B),
        icon: Icons.restaurant_outlined,
        onTap: onOpenCollection,
      ),
      if (onOpenNutritionGoals != null)
        (
          title: 'Target Gizi',
          subtitle: 'Atur target asupan harianmu',
          action: 'Atur target',
          image: 'assets/images/banners/nutrition_target.jpg',
          color: const Color(0xFF0D5A27),
          icon: Icons.monitor_heart_outlined,
          onTap: onOpenNutritionGoals,
        ),
      if (onOpenAchievements != null)
        (
          title: 'Tantangan Streak',
          subtitle: streakDays > 0
              ? '$streakDays hari beruntun. Yuk lanjutkan!'
              : 'Mulai kebiasaan baik hari ini',
          action: 'Lihat pencapaian',
          image: 'assets/images/banners/daily_streak.jpg',
          color: const Color(0xFF81511C),
          icon: Icons.local_fire_department_outlined,
          onTap: onOpenAchievements,
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final available = constraints.maxWidth;
            final width = features.length == 1
                ? available
                : (available * .85).clamp(0.0, 400.0);
            return ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(
                dragDevices: {
                  ...ScrollConfiguration.of(context).dragDevices,
                  PointerDeviceKind.mouse,
                },
              ),
              child: SingleChildScrollView(
                key: const PageStorageKey('home-featured-scroll'),
                scrollDirection: Axis.horizontal,
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [
                      for (final feature in features)
                        SizedBox(
                          width: width,
                          child: _FeaturedCard(
                            title: feature.title,
                            subtitle: feature.subtitle,
                            action: feature.action,
                            assetPath: feature.image,
                            color: feature.color,
                            fallbackIcon: feature.icon,
                            onTap: feature.onTap,
                            imageSize: (width * .44).clamp(80.0, 166.0),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard({
    required this.title,
    required this.subtitle,
    required this.action,
    required this.assetPath,
    required this.color,
    required this.fallbackIcon,
    required this.onTap,
    required this.imageSize,
  });

  final String title;
  final String subtitle;
  final String action;
  final String assetPath;
  final Color color;
  final IconData fallbackIcon;
  final VoidCallback? onTap;
  final double imageSize;

  @override
  Widget build(BuildContext context) => Material(
    color: color,
    borderRadius: BorderRadius.circular(20),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Stack(
        children: [
          Positioned(
            top: -30,
            right: -20,
            child: ExcludeSemantics(
              child: Container(
                width: imageSize + 34,
                height: imageSize + 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withAlpha(48)),
                ),
              ),
            ),
          ),
          Positioned(
            top: -14,
            right: -12,
            child: ExcludeSemantics(
              child: ClipOval(
                child: AssetImageWithFallback(
                  assetPath: assetPath,
                  fallbackIcon: fallbackIcon,
                  width: imageSize,
                  height: imageSize,
                ),
              ),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 160),
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 16, imageSize - 4, 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: EditorialTheme.of(context)
                        .heading(size: 23)
                        .copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                  if (onTap != null) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            action,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const ExcludeSemantics(
                          child: Icon(
                            Icons.arrow_forward,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
