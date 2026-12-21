import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/theme/editorial_theme.dart';
import 'package:budget_bites/core/utils/formatters.dart';
import 'package:budget_bites/core/widgets/asset_image.dart';
import 'package:budget_bites/features/meals/models/meal.dart';
import 'package:budget_bites/features/meals/models/planned_meal.dart';
import 'package:flutter/material.dart';

String scheduledMealTime(PlannedMeal? entry) => entry == null
    ? 'Belum dijadwalkan'
    : '${entry.scheduledAt.hour.toString().padLeft(2, '0')}:${entry.scheduledAt.minute.toString().padLeft(2, '0')}';

class DailyMealCard extends StatelessWidget {
  const DailyMealCard({required this.meal, this.entry, this.onTap, super.key});

  final Meal meal;
  final PlannedMeal? entry;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = EditorialTheme.of(context);
    final servings = entry?.servings ?? 1;
    final calories = (meal.calories * servings).round();
    final price = formatRupiah((meal.price * servings).round());
    final time = scheduledMealTime(entry);
    return Semantics(
      label: '${meal.name}. $time. $calories kkal. $price. Buka detail menu.',
      button: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          side: BorderSide(color: colors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 1.5,
                child: AssetImageWithFallback(
                  assetPath: meal.imageAsset,
                  fallbackIcon: Icons.restaurant_outlined,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meal.name,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                        color: colors.ink,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spaceSm),
                    Text(
                      '$time · $calories kkal',
                      style: TextStyle(fontSize: 11, color: colors.muted),
                    ),
                    const SizedBox(height: AppConstants.spaceSm),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        price,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: colors.green,
                        ),
                      ),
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
