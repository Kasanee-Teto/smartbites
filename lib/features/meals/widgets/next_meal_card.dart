import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/theme/editorial_theme.dart';
import 'package:budget_bites/core/widgets/asset_image.dart';
import 'package:budget_bites/features/meals/logic/meal_planning.dart';
import 'package:budget_bites/features/meals/models/meal.dart';
import 'package:budget_bites/features/meals/models/planned_meal.dart';
import 'package:budget_bites/features/meals/widgets/daily_meal_card.dart';
import 'package:flutter/material.dart';

class NextMealCard extends StatelessWidget {
  const NextMealCard({
    required this.meal,
    required this.entry,
    this.onTap,
    super.key,
  });

  final Meal meal;
  final PlannedMeal entry;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = EditorialTheme.of(context);
    final schedule = '${scheduledMealTime(entry)} · ${meal.category}';
    final nutrition =
        '${(meal.calories * entry.servings).round()} kkal · ${nutrientNumber(entry.servings)} porsi';
    return Semantics(
      label: '$schedule. ${meal.name}. $nutrition. Buka detail menu.',
      button: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: colors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                AssetImageWithFallback(
                  assetPath: meal.imageAsset,
                  width: 96,
                  height: 108,
                  borderRadius: BorderRadius.circular(14),
                ),
                const SizedBox(width: AppConstants.spaceMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Icon(Icons.schedule, size: 18, color: colors.green),
                          Text(
                            schedule,
                            style: TextStyle(
                              color: colors.green,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppConstants.spaceSm),
                      Text(
                        meal.name,
                        style: TextStyle(
                          color: colors.ink,
                          fontSize: 18,
                          height: 1.2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppConstants.spaceSm),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              nutrition,
                              style: TextStyle(
                                color: colors.muted,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppConstants.spaceSm),
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: colors.sage,
                              borderRadius: BorderRadius.circular(
                                AppConstants.radiusLg,
                              ),
                            ),
                            child: Icon(
                              Icons.arrow_forward,
                              size: 20,
                              color: colors.green,
                            ),
                          ),
                        ],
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
