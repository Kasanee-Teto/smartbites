// Owner: Louis | FR: FR-01
// Design: stitch_smartbites_meal_budget_planner/smartbites_welcome_onboarding/code.html

import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/utils/responsive_breakpoints.dart';
import 'package:budget_bites/core/widgets/app_logo.dart';
import 'package:budget_bites/core/widgets/asset_image.dart';
import 'package:budget_bites/core/widgets/page_dots.dart';
import 'package:budget_bites/core/widgets/sdg_badge.dart';
import 'package:budget_bites/features/profile/models/user_profile.dart';
import 'package:budget_bites/navigation/main_navigation.dart';
import 'package:flutter/material.dart';

class OnboardingBullet {
  const OnboardingBullet({
    required this.icon,
    required this.title,
    required this.description,
    this.sdgTag,
  });
  final IconData icon;
  final String title;
  final String description;
  final String? sdgTag;
}

class OnboardingSlide {
  const OnboardingSlide({
    required this.imageAsset,
    required this.category,
    required this.title,
    required this.badgeText,
    required this.badgeIcon,
    required this.bullets,
    this.secondaryBadgeText,
    this.secondaryBadgeIcon,
  });
  final String imageAsset;
  final String category;
  final String title;
  final String badgeText;
  final IconData badgeIcon;
  final String? secondaryBadgeText;
  final IconData? secondaryBadgeIcon;
  final List<OnboardingBullet> bullets;
}

const List<OnboardingSlide> _slides = [
  OnboardingSlide(
    imageAsset: 'assets/images/onboardings/onboarding_1.png',
    category: 'POLA MAKAN ANTI KANKER (KANTONG KERING)',
    title: 'Makan Enak, Hemat & Sehat Tanpa Boros',
    badgeText: 'Rp 12.500 / porsi',
    badgeIcon: Icons.eco,
    bullets: [
      OnboardingBullet(
        icon: Icons.calendar_month,
        title: 'Menu Mingguan Ramah Kantong Kos',
        description:
            'Optimasi belanja pasar mingguan mulai Rp 75.000 per minggu.',
      ),
      OnboardingBullet(
        icon: Icons.water_drop,
        title: 'Pantau Hidrasi 1-Ketukan',
        description:
            'Target harian 2 liter air terjaga tanpa repot mengetik detail.',
        sdgTag: 'SDG 3',
      ),
      OnboardingBullet(
        icon: Icons.inventory_2,
        title: 'Pantry Pintar Anti Basi',
        description:
            'Pengingat kadaluwarsa bahan makanan & kreasi resep sisa kulkas.',
        sdgTag: 'SDG 12.3',
      ),
    ],
  ),
  OnboardingSlide(
    imageAsset: 'assets/images/onboardings/onboarding_2.png',
    category: 'TRANSPARANSI DOMPET MAHASISWA',
    title: 'Alokasi Uang Makan Realistis',
    badgeText: 'Pantau Estimasi Mingguan',
    badgeIcon: Icons.savings,
    bullets: [
      OnboardingBullet(
        icon: Icons.price_change,
        title: 'Target Harian Rp 30.000 - Rp 50.000',
        description:
            'Pengingat pintar jika jajan melebihi batas aman hari ini.',
      ),
      OnboardingBullet(
        icon: Icons.shopping_basket,
        title: 'Daftar Belanja Pasar Tradisional',
        description:
            'Dikelompokkan otomatis berdasarkan lorong sayur, bumbu & lauk.',
      ),
      OnboardingBullet(
        icon: Icons.receipt_long,
        title: 'Pencatatan Cepat < 10 Detik',
        description: 'Tanpa ribet input manual rincian struk belanjaan.',
      ),
    ],
  ),
  OnboardingSlide(
    imageAsset: 'assets/images/onboardings/onboarding_3.png',
    category: 'MISI HARIAN MENYENANGKAN',
    title: 'Bentuk Rutinitas Sehat & Berkelanjutan',
    badgeText: '8 Lencana Siap Diraih',
    badgeIcon: Icons.verified,
    bullets: [
      OnboardingBullet(
        icon: Icons.local_fire_department,
        title: 'Konsistensi Streak Harian',
        description:
            'Bangun kebiasaan makan teratur dan minum air cukup setiap hari.',
      ),
      OnboardingBullet(
        icon: Icons.recycling,
        title: 'Catat & Kurangi Makanan Terbuang',
        description: 'Pantau estimasi kerugian makanan terbuang untuk mendukung SDG 12.3.',
      ),
      OnboardingBullet(
        icon: Icons.tips_and_updates,
        title: 'Tips Anak Kos Realistis',
        description:
            'Resep praktis hanya bermodal rice cooker atau teflon satu wajan.',
      ),
    ],
  ),
];

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.onFinish, this.onThemeModeChanged});
  final ValueChanged<UserProfile>? onFinish;
  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _finishOnboarding() {
    if (widget.onFinish != null) {
      widget.onFinish!(
        const UserProfile(
          weeklyBudget: 300000,
          waterTargetMl: 2000,
          allergies: [],
          preferences: ['Hemat', 'Tinggi Protein'],
        ),
      );
      return;
    }

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) =>
            MainNavigation(onThemeModeChanged: widget.onThemeModeChanged),
      ),
      (_) => false,
    );
  }

  void _nextPage() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finishOnboarding();
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _currentPage == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _currentPage > 0) {
          _previousPage();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final windowSize = windowSizeFor(constraints.maxWidth);
              final isWide = windowSize != WindowSize.compact;

              return Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: isWide ? 880.0 : double.infinity,
                  ),
                  child: Column(
                    children: [
                      // 1. Top Bar: Logo, Title, SDG Badges, Lewati button
                      _buildTopBar(context),

                      // 2. PageView carousel taking remaining space
                      Expanded(
                        child: PageView.builder(
                          controller: _pageController,
                          itemCount: _slides.length,
                          onPageChanged: (index) {
                            setState(() {
                              _currentPage = index;
                            });
                          },
                          itemBuilder: (context, index) {
                            return _buildSlide(context, _slides[index], isWide);
                          },
                        ),
                      ),

                      // 3. Dot Indicator (PageDots)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: PageDots(
                          count: _slides.length,
                          currentIndex: _currentPage,
                          onDotTapped: (index) {
                            _pageController.animateToPage(
                              index,
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOutCubic,
                            );
                          },
                        ),
                      ),

                      // 4. Bottom Sticky Action Area
                      _buildBottomActions(context),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spaceMd,
        vertical: AppConstants.spaceXs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const AppLogo(size: 32),
                    const SizedBox(width: AppConstants.spaceSm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  AppConstants.appName,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: colorScheme.primary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: AppConstants.spaceXs),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.secondaryFixed,
                                  borderRadius: BorderRadius.circular(
                                    AppConstants.radiusFull,
                                  ),
                                ),
                                child: Text(
                                  'v1.0',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colorScheme.onSecondaryFixed,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 9,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            'Sahabat Sehat Anak Kos',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontSize: 10,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppConstants.spaceXs),
              TextButton(
                onPressed: _finishOnboarding,
                style: TextButton.styleFrom(
                  backgroundColor: colorScheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppConstants.radiusFull,
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                ),
                child: Text(
                  'Lewati',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // SDG Badges Bar
          const SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                SdgBadge.sdg3(),
                SizedBox(width: AppConstants.spaceXs),
                SdgBadge.sdg12(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlide(BuildContext context, OnboardingSlide slide, bool isWide) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final imageWidget = Container(
      height: isWide ? 260.0 : 170.0,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AssetImageWithFallback(
            assetPath: slide.imageAsset,
            fallbackIcon: Icons.restaurant,
          ),
          // Top Left Badge
          Positioned(
            top: 10,
            left: 10,
            right: 10,
            child: Align(
              alignment: Alignment.topLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLowest.withAlpha(230),
                  borderRadius: BorderRadius.circular(AppConstants.radiusFull),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(slide.badgeIcon, size: 14, color: colorScheme.primary),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        slide.badgeText,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w800,
                          fontSize: 10,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Bottom Right Badge (if exists)
          if (slide.secondaryBadgeText != null)
            Positioned(
              bottom: 10,
              right: 10,
              left: 10,
              child: Align(
                alignment: Alignment.bottomRight,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.tertiaryContainer,
                    borderRadius: BorderRadius.circular(
                      AppConstants.radiusFull,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 4,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (slide.secondaryBadgeIcon != null) ...[
                        Icon(
                          slide.secondaryBadgeIcon,
                          size: 14,
                          color: colorScheme.onTertiary,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Flexible(
                        child: Text(
                          slide.secondaryBadgeText!,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onTertiary,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    final textContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Category Label
        Text(
          slide.category,
          style: theme.textTheme.labelSmall?.copyWith(
            color: colorScheme.primary,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 2),
        // Title
        Text(
          slide.title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
            height: 1.25,
          ),
        ),
        const SizedBox(height: AppConstants.spaceSm),
        // Bullets List
        ...slide.bullets.map((bullet) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: colorScheme.primaryFixed,
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusSm,
                      ),
                    ),
                    child: Icon(
                      bullet.icon,
                      size: 16,
                      color: colorScheme.onPrimaryFixed,
                    ),
                  ),
                  const SizedBox(width: AppConstants.spaceSm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 4,
                          runSpacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              bullet.title,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurface,
                              ),
                            ),
                            if (bullet.sdgTag != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.tertiaryFixedDim,
                                  borderRadius: BorderRadius.circular(
                                    AppConstants.radiusSm,
                                  ),
                                ),
                                child: Text(
                                  bullet.sdgTag!,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.onTertiaryFixed,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 1),
                        Text(
                          bullet.description,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 10.5,
                            height: 1.25,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spaceMd,
        vertical: AppConstants.spaceXs,
      ),
      child: isWide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: imageWidget),
                const SizedBox(width: AppConstants.spaceLg),
                Expanded(flex: 6, child: textContent),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                imageWidget,
                const SizedBox(height: AppConstants.spaceSm),
                textContent,
              ],
            ),
    );
  }

  Widget _buildBottomActions(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isLastSlide = _currentPage == _slides.length - 1;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spaceMd,
        vertical: AppConstants.spaceXs,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Primary Button
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: isLastSlide ? _finishOnboarding : _nextPage,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spaceMd,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConstants.radiusFull),
                ),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      isLastSlide
                          ? 'Mulai Rencanakan Makan (3 Menit)'
                          : 'Lanjut',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: AppConstants.spaceSm),
                    Icon(
                      isLastSlide ? Icons.rocket_launch : Icons.arrow_forward,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),

          // Secondary Demo Button
          TextButton(
            onPressed: _finishOnboarding,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 8),
            ),
            child: Text(
              'Sudah punya data demo? Masuk Langsung',
              style: theme.textTheme.labelMedium?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          // Academic Footer Note
          Text(
            'Proyek Flutter MD3 • UTS & UAS Pemrograman Mobile\n'
            'Teknik Informatika • Indonesia Mandiri Sehat',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.outline,
              fontSize: 9,
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}
