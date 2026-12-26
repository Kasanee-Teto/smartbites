// Owner: Jessica | Meal catalog, plan, and diary cards.

import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/theme/editorial_theme.dart';
import 'package:budget_bites/core/utils/formatters.dart';
import 'package:budget_bites/core/widgets/asset_image.dart';
import 'package:budget_bites/core/widgets/list_tile_spacing.dart';
import 'package:budget_bites/features/meals/logic/meal_planning.dart';
import 'package:budget_bites/features/meals/models/meal.dart';
import 'package:flutter/material.dart';

class MealCard extends StatelessWidget {
  const MealCard({
    required this.meal,
    this.servings = 1,
    this.time,
    this.isEaten,
    this.hasAllergy = false,
    this.compactPlan = false,
    this.showEatenChecklist = false,
    this.preferenceMismatch = false,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.onSelect,
    this.onEatenChanged,
    super.key,
  });
  final Meal meal;
  final double servings;
  final String? time;
  final bool? isEaten;
  final bool hasAllergy;
  final bool compactPlan;
  final bool showEatenChecklist;
  final bool preferenceMismatch;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onSelect;
  final ValueChanged<bool>? onEatenChanged;

  @override
  Widget build(BuildContext context) {
    if (compactPlan) return _planCard(context);
    final theme = Theme.of(context);
    final protein = nutrientNumber(meal.nutrition.proteinGrams * servings);
    final carbs = nutrientNumber(meal.nutrition.carbohydrateGrams * servings);
    final fat = nutrientNumber(meal.nutrition.totalFatGrams * servings);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExcludeSemantics(
                        child: AssetImageWithFallback(
                          assetPath: meal.imageAsset,
                          width: 72,
                          height: 80,
                          fallbackIcon: Icons.restaurant,
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusMd,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppConstants.spaceSm + 4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (time != null)
                              Text(
                                '$time • ${nutrientNumber(servings)} porsi',
                                style: theme.textTheme.labelMedium,
                              ),
                            Semantics(
                              header: true,
                              child: Text(
                                meal.name,
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            const SizedBox(height: AppConstants.spaceXs),
                            Text(
                              meal.source.label,
                              style: TextStyle(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (onEdit != null || onDelete != null)
                        PopupMenuButton<String>(
                          tooltip: 'Tindakan menu',
                          onSelected: (action) {
                            if (action == 'edit') onEdit?.call();
                            if (action == 'delete') onDelete?.call();
                          },
                          itemBuilder: (_) => [
                            if (onEdit != null)
                              const PopupMenuItem(
                                value: 'edit',
                                child: Text('Ubah jadwal'),
                              ),
                            if (onDelete != null)
                              const PopupMenuItem(
                                value: 'delete',
                                child: Text('Hapus menu'),
                              ),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: AppConstants.spaceSm + 4),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      Text(
                        formatRupiah((meal.price * servings).round()),
                        style: TextStyle(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text('${(meal.calories * servings).round()} kkal'),
                      Text(
                        meal.source == MealSource.cook
                            ? '${meal.cookTimeMinutes} menit masak'
                            : 'Siap makan',
                      ),
                    ],
                  ),
                  const SizedBox(height: AppConstants.spaceXs + 2),
                  Text(
                    'Protein $protein g • Karbo $carbs g • Lemak $fat g',
                    style: theme.textTheme.bodySmall,
                  ),
                  if (meal.diet != null) ...[
                    const SizedBox(height: AppConstants.spaceXs + 2),
                    Text(
                      'Tag resep: ${meal.diet!.label}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                  if (hasAllergy) ...[
                    const SizedBox(height: AppConstants.spaceSm),
                    Text(
                      'Mengandung alergen profil Anda',
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (isEaten != null)
            ListTileSpacing(
              child: CheckboxListTile(
                title: Text(isEaten! ? 'Sudah dimakan' : 'Tandai dimakan'),
                value: isEaten,
                onChanged: onEatenChanged == null
                    ? null
                    : (value) => onEatenChanged!(value ?? false),
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ),
          if (onSelect != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  TextButton(
                    onPressed: onTap,
                    child: const Text('Lihat detail'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: onSelect,
                    icon: const Icon(Icons.add),
                    label: const Text('Pilih menu'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _planCard(BuildContext context) {
    final colors = EditorialTheme.of(context);
    final schedule =
        '${meal.category} · ${time ?? ''}${showEatenChecklist ? ' · ${nutrientNumber(servings)} porsi' : ''}';
    final amount =
        '${formatRupiah((meal.price * servings).round())} · ${(meal.calories * servings).round()} kkal';
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        side: BorderSide(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: AssetImageWithFallback(
                      assetPath: meal.imageAsset,
                      width: 72,
                      height: 72,
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusMd,
                      ),
                      fallbackIcon: Icons.restaurant,
                    ),
                  ),
                  const SizedBox(width: AppConstants.spaceSm + 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          schedule,
                          style: TextStyle(
                            color: colors.muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceXs),
                        Text(
                          meal.name,
                          style: TextStyle(
                            color: colors.ink,
                            height: 1.25,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceXs),
                        Text(
                          meal.source.label,
                          style: TextStyle(
                            color: colors.green,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceXs + 2),
                        Text(
                          amount,
                          style: TextStyle(
                            color: colors.muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (isEaten == true && !showEatenChecklist)
                          Text(
                            'Sudah dimakan',
                            style: TextStyle(color: colors.green, fontSize: 12),
                          ),
                        if (hasAllergy)
                          Text(
                            'Alergen sesuai profil Anda',
                            style: TextStyle(
                              color: colors.theme.colorScheme.error,
                              fontSize: 12,
                            ),
                          )
                        else if (preferenceMismatch)
                          Text(
                            'Di luar preferensi makan',
                            style: TextStyle(color: colors.muted, fontSize: 12),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppConstants.spaceSm),
                  ExcludeSemantics(
                    child: Icon(
                      Icons.arrow_forward,
                      color: colors.green,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (showEatenChecklist && isEaten != null) ...[
            CheckboxListTile(
              value: isEaten,
              title: const Text('Sudah dimakan'),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              onChanged: onEatenChanged == null
                  ? null
                  : (value) => onEatenChanged!(value ?? false),
            ),
          ],
        ],
      ),
    );
  }
}
