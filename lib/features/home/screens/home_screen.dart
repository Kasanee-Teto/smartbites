// Owner: Louis | Editorial Beranda, composed from feature-owned summaries.

import 'package:budget_bites/core/theme/editorial_theme.dart';
import 'package:budget_bites/core/utils/responsive_breakpoints.dart';
import 'package:budget_bites/core/widgets/profile_avatar.dart';
import 'package:budget_bites/features/home/widgets/featured_carousel.dart';
import 'package:budget_bites/features/hydration/widgets/water_overview_card.dart';
import 'package:budget_bites/features/meals/logic/next_meal.dart';
import 'package:budget_bites/features/meals/models/meal.dart';
import 'package:budget_bites/features/meals/models/planned_meal.dart';
import 'package:budget_bites/features/meals/widgets/budget_overview_card.dart';
import 'package:budget_bites/features/meals/widgets/next_meal_card.dart';
import 'package:budget_bites/features/pantry/models/pantry_item.dart';
import 'package:budget_bites/features/pantry/widgets/pantry_priority_card.dart';
import 'package:budget_bites/features/profile/models/user_profile.dart';
import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    required this.profile,
    this.userName = 'Rani',
    this.todayMeals = const [],
    this.todayEntries = const [],
    this.pantryItems = const [],
    this.totalWeeklyBudget = 300000,
    this.currentSpent = 0,
    this.todayWaterMl = 0,
    this.streakDays = 0,
    this.today,
    this.now,
    this.onOpenCollection,
    this.onOpenNutritionGoals,
    this.onOpenAchievements,
    this.onOpenMealPlan,
    this.onOpenMealDetail,
    this.onOpenInsight,
    this.onOpenWater,
    this.onOpenPantry,
    this.onOpenGrocery,
    this.onOpenProfile,
    super.key,
  });
  final UserProfile profile;
  final String userName;
  final List<Meal> todayMeals;
  final List<PlannedMeal> todayEntries;
  final List<PantryItem> pantryItems;
  final int totalWeeklyBudget;
  final int currentSpent;
  final int todayWaterMl;
  final int streakDays;
  final DateTime? today;
  final DateTime? now;
  final VoidCallback? onOpenCollection;
  final VoidCallback? onOpenNutritionGoals;
  final VoidCallback? onOpenAchievements;
  final VoidCallback? onOpenMealPlan;
  final ValueChanged<Meal>? onOpenMealDetail;
  final VoidCallback? onOpenInsight;
  final VoidCallback? onOpenWater;
  final VoidCallback? onOpenPantry;
  final VoidCallback? onOpenGrocery;
  final VoidCallback? onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final colors = EditorialTheme.of(context);
    return Material(
      color: colors.background,
      child: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact =
                windowSizeFor(constraints.maxWidth) == WindowSize.compact;
            final desktop = constraints.maxWidth > 1024;
            final gutter = compact ? 16.0 : 24.0;
            final menu = _menu(colors);
            final summary = _summary(colors);
            final pantry = _pantry(colors);
            final wisdom = _wisdom(colors);
            final hero = FeaturedCarousel(
              mealImage: todayMeals.firstOrNull?.imageAsset ?? '',
              streakDays: streakDays,
              onOpenCollection: onOpenCollection,
              onOpenNutritionGoals: onOpenNutritionGoals,
              onOpenAchievements: onOpenAchievements,
            );
            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: desktop ? 1120 : 840),
                child: SingleChildScrollView(
                  key: const PageStorageKey('beranda-scroll'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _header(colors, gutter),
                      Padding(
                        padding: EdgeInsets.fromLTRB(gutter, 24, gutter, 112),
                        child: desktop
                            ? Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        hero,
                                        const SizedBox(height: 24),
                                        menu,
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 24),
                                  Expanded(
                                    flex: 2,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        summary,
                                        const SizedBox(height: 24),
                                        pantry,
                                        const SizedBox(height: 24),
                                        wisdom,
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  hero,
                                  const SizedBox(height: 24),
                                  summary,
                                  const SizedBox(height: 24),
                                  menu,
                                  const SizedBox(height: 24),
                                  pantry,
                                  const SizedBox(height: 24),
                                  wisdom,
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _header(EditorialTheme colors, double gutter) => Container(
    padding: EdgeInsets.fromLTRB(gutter, 16, gutter, 16),
    decoration: BoxDecoration(
      color: colors.sage,
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: onOpenProfile,
                customBorder: const CircleBorder(),
                child: Semantics(
                  label: 'Buka profil $name',
                  button: true,
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: ExcludeSemantics(
                        child: ProfileAvatar(
                          assetPath: profile.avatarAsset,
                          name: name,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Semantics(
                header: true,
                child: Text('Halo, $name!', style: colors.heading(size: 28)),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        IconButton.filledTonal(
          tooltip: 'Buka insight',
          onPressed: onOpenInsight,
          style: IconButton.styleFrom(
            backgroundColor: colors.surface,
            foregroundColor: colors.green,
            minimumSize: const Size(48, 48),
            side: BorderSide(color: colors.border),
          ),
          icon: const Icon(Icons.lightbulb_outline),
        ),
      ],
    ),
  );

  String get name => userName.trim().isEmpty ? 'Rani' : userName.trim();

  Widget _heading(String text, EditorialTheme colors) =>
      Semantics(header: true, child: Text(text, style: colors.heading()));

  Widget _summary(EditorialTheme colors) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heading('Ringkasan', colors),
      const SizedBox(height: 12),
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: BudgetOverviewCard(
                budget: totalWeeklyBudget,
                plannedCost: currentSpent,
                onTap: onOpenInsight,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: WaterOverviewCard(
                currentMl: todayWaterMl,
                targetMl: profile.waterTargetMl,
                onTap: onOpenWater,
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _menu(EditorialTheme colors) {
    final entry = nextPlannedMeal(
      todayEntries,
      todayMeals,
      now ?? DateTime.now(),
    );
    final meal = entry == null
        ? null
        : todayMeals.firstWhere((meal) => meal.id == entry.mealId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [
            _heading('Menu berikutnya', colors),
            TextButton.icon(
              onPressed: onOpenMealPlan,
              style: TextButton.styleFrom(
                foregroundColor: colors.green,
                minimumSize: const Size(48, 48),
                padding: EdgeInsets.zero,
              ),
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.chevron_right, size: 18),
              label: const Text(
                'Lihat rencana',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (entry != null && meal != null)
          NextMealCard(
            meal: meal,
            entry: entry,
            onTap: onOpenMealDetail == null
                ? null
                : () => onOpenMealDetail!(meal),
          )
        else ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'Tidak ada menu berikutnya hari ini',
              style: TextStyle(color: colors.muted),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: onOpenMealPlan,
              child: const Text('Rencanakan menu'),
            ),
          ),
        ],
      ],
    );
  }

  Widget _pantry(EditorialTheme colors) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heading('Pakai dulu', colors),
      const SizedBox(height: 12),
      PantryPriorityCard(
        items: pantryItems,
        today: today ?? DateTime.now(),
        onOpenPantry: onOpenPantry,
      ),
    ],
  );

  Widget _wisdom(EditorialTheme colors) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heading('Pilihan Bijak', colors),
      const SizedBox(height: 12),
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _wiseCard(
                colors,
                '✧',
                Icons.restaurant_outlined,
                'Masak sesuai porsi',
                'Rencanakan jumlah sebelum memasak!',
                onOpenMealPlan,
                colors.sage,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _wiseCard(
                colors,
                '✦',
                Icons.shopping_bag_outlined,
                'Belanja sesuai daftar',
                'Cek stok, lalu beli yang masih kurang!',
                onOpenGrocery,
                colors.soft,
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _wiseCard(
    EditorialTheme colors,
    String index,
    IconData icon,
    String title,
    String description,
    VoidCallback? onTap,
    Color background,
  ) => Material(
    color: background,
    borderRadius: BorderRadius.circular(16),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: colors.surface,
                  child: Icon(icon, size: 19, color: colors.green),
                ),
                const Spacer(),
                ExcludeSemantics(
                  child: Text(
                    index,
                    style: TextStyle(
                      color: colors.green,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                color: colors.green,
                fontSize: 14,
                height: 1.25,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: TextStyle(color: colors.muted, fontSize: 12, height: 1.35),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Icon(Icons.chevron_right, size: 18, color: colors.green),
            ),
          ],
        ),
      ),
    ),
  );
}
