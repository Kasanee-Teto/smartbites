import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/theme/app_colors.dart';
import 'package:budget_bites/core/theme/editorial_theme.dart';
import 'package:budget_bites/core/utils/formatters.dart';
import 'package:budget_bites/core/widgets/asset_image.dart';
import 'package:budget_bites/features/meals/models/meal.dart';
import 'package:budget_bites/features/meals/models/planned_meal.dart';
import 'package:budget_bites/features/meals/widgets/daily_meal_card.dart';
import 'package:budget_bites/features/meals/widgets/featured_menu_banner.dart';
import 'package:flutter/material.dart';

class MealCollectionScreen extends StatelessWidget {
  const MealCollectionScreen({
    required this.entries,
    required this.meals,
    required this.onOpenMealPlan,
    required this.onOpenMealDetail,
    super.key,
  });

  final List<PlannedMeal> entries;
  final List<Meal> meals;
  final VoidCallback onOpenMealPlan;
  final ValueChanged<Meal> onOpenMealDetail;

  @override
  Widget build(BuildContext context) {
    final colors = EditorialTheme.of(context);
    final catalog = {for (final meal in meals) meal.id: meal};
    final available = entries
        .where((entry) => catalog.containsKey(entry.mealId))
        .toList();
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton.filledTonal(
                    tooltip: 'Kembali ke Beranda',
                    onPressed: () => Navigator.of(context).pop(),
                    style: IconButton.styleFrom(
                      backgroundColor: colors.surface,
                      foregroundColor: colors.green,
                      minimumSize: const Size(48, 48),
                    ),
                    icon: const Icon(Icons.arrow_back),
                  ),
                ),
                const SizedBox(height: AppConstants.spaceLg),
                FeaturedMenuBanner(
                  meal: available.isEmpty
                      ? null
                      : catalog[available.first.mealId],
                ),
                const SizedBox(height: AppConstants.spaceLg),
                Semantics(
                  header: true,
                  child: Text('Isi koleksi', style: colors.heading(size: 26)),
                ),
                const SizedBox(height: AppConstants.spaceMd),
                if (available.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'Belum ada catatan untuk menu hari ini. Tambahkan menu pada rencana makan!',
                      style: TextStyle(color: colors.muted),
                    ),
                  )
                else
                  for (final entry in available) ...[
                    _CollectionRow(
                      meal: catalog[entry.mealId]!,
                      entry: entry,
                      onTap: () => onOpenMealDetail(catalog[entry.mealId]!),
                    ),
                    const SizedBox(height: AppConstants.spaceMd),
                  ],
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: onOpenMealPlan,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.forest,
                    foregroundColor: Colors.white,
                    textStyle: Theme.of(context).textTheme.labelLarge!
                        .copyWith(fontWeight: FontWeight.w700),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                  ),
                  child: const Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Pindah ke halaman menu',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                      SizedBox(width: 12),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: Color(0xFF2B7936),
                          shape: BoxShape.circle,
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(AppConstants.spaceSm),
                          child: Icon(Icons.arrow_forward, size: 20),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CollectionRow extends StatelessWidget {
  const _CollectionRow({
    required this.meal,
    required this.entry,
    required this.onTap,
  });
  final Meal meal;
  final PlannedMeal entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = EditorialTheme.of(context);
    final time = scheduledMealTime(entry);
    final price = formatRupiah((meal.price * entry.servings).round());
    final portions = entry.servings
        .toString()
        .replaceFirst(RegExp(r'\.0$'), '')
        .replaceAll('.', ',');
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spaceMd),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: AssetImageWithFallback(
                  assetPath: meal.imageAsset,
                  width: 80,
                  height: 88,
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              const SizedBox(width: AppConstants.spaceMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${meal.category} · $time',
                      style: TextStyle(
                        color: colors.muted,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spaceSm),
                    Text(
                      meal.name,
                      style: TextStyle(
                        color: colors.ink,
                        fontSize: 16,
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spaceSm),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final metadata = Text(
                          '${(meal.calories * entry.servings).round()} kkal · $portions porsi',
                          style: TextStyle(color: colors.muted, fontSize: 13),
                        );
                        final amount = Text(
                          price,
                          style: TextStyle(
                            color: colors.green,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        );
                        if (constraints.maxWidth < 200 ||
                            MediaQuery.textScalerOf(context).scale(13) > 18) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              metadata,
                              const SizedBox(height: AppConstants.spaceSm),
                              Align(
                                alignment: Alignment.centerRight,
                                child: amount,
                              ),
                            ],
                          );
                        }
                        return Row(
                          children: [
                            Expanded(child: metadata),
                            const SizedBox(width: AppConstants.spaceSm + 4),
                            amount,
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
