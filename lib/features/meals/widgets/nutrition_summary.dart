// Owner: Jessica | Per-serving nutrition totals and user-defined goals.

import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/theme/editorial_theme.dart';
import 'package:budget_bites/core/widgets/option_icon.dart';
import 'package:budget_bites/features/meals/logic/meal_planning.dart';
import 'package:budget_bites/features/meals/models/meal.dart';
import 'package:budget_bites/features/meals/models/planned_meal.dart';
import 'package:flutter/material.dart';

enum NutritionSummaryMode { tracking, mealDetail }

class NutritionSummary extends StatelessWidget {
  const NutritionSummary({
    required this.entries,
    required this.meals,
    required this.goals,
    this.focus = NutritionFocus.general,
    this.allNutrients = false,
    this.mode = NutritionSummaryMode.tracking,
    super.key,
  });
  final List<PlannedMeal> entries;
  final List<Meal> meals;
  final Map<Nutrient, double> goals;
  final NutritionFocus focus;
  final bool allNutrients;
  final NutritionSummaryMode mode;

  @override
  Widget build(BuildContext context) {
    final isDetail = mode == NutritionSummaryMode.mealDetail;
    final catalog = {for (final m in meals) m.id: m};
    const energy = [
      Nutrient.calories,
      Nutrient.sugar,
      Nutrient.fat,
      Nutrient.carbs,
      Nutrient.protein,
      Nutrient.saturatedFat,
    ];
    final nutrients = allNutrients && focus == NutritionFocus.general
        ? [
            Nutrient.protein,
            Nutrient.fiber,
            Nutrient.sodium,
            Nutrient.cholesterol,
          ]
        : focusNutrients(focus);
    double? goalFor(Nutrient n) {
      if (isDetail) return null;
      final goal = goals[n];
      return goal != null && goal.isFinite && goal > 0 ? goal : null;
    }

    final colors = EditorialTheme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      color: colors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        side: BorderSide(color: colors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ringkasan gizi',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (isDetail) ...[
              const SizedBox(height: AppConstants.spaceXs),
              Text(
                'Informasi gizi berdasarkan jumlah porsi',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 12),
            if (allNutrients) ...[
              ExpansionTile(
                key: PageStorageKey<String>(
                  'energy_${mode.name}_${focus.name}',
                ),
                tilePadding: EdgeInsets.zero,
                initiallyExpanded: true,
                shape: const Border(),
                collapsedShape: const Border(),
                title: Text(
                  'Energi & makro',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                children: [
                  const SizedBox(height: AppConstants.spaceXs),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final minimumWidth = MediaQuery.textScalerOf(context)
                          .scale(90);
                      final columns = (constraints.maxWidth / minimumWidth)
                          .floor()
                          .clamp(1, isDetail ? 3 : 6);
                      final gap = isDetail ? 12.0 : 6.0;
                      final width =
                          (constraints.maxWidth - (columns - 1) * gap) /
                          columns;
                      return Wrap(
                        spacing: gap,
                        runSpacing: isDetail ? 24 : 16,
                        children: [
                          for (final nutrient in energy)
                            SizedBox(
                              width: width,
                              child: isDetail
                                  ? _NutrientDetail(
                                      nutrient: nutrient,
                                      total: sumNutrient(
                                        entries,
                                        catalog,
                                        nutrient,
                                      ),
                                    )
                                  : _NutrientRing(
                                      nutrient: nutrient,
                                      total: sumNutrient(
                                        entries,
                                        catalog,
                                        nutrient,
                                      ),
                                      goal: goalFor(nutrient),
                                    ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ],
            if (allNutrients)
              ExpansionTile(
                key: PageStorageKey<String>(
                  'wellness_${mode.name}_${focus.name}',
                ),
                tilePadding: EdgeInsets.zero,
                initiallyExpanded: true,
                shape: const Border(),
                collapsedShape: const Border(),
                title: Text(
                  focus == NutritionFocus.general
                      ? 'Serat, natrium & kolesterol'
                      : 'Fokus ${focus.label}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                children: [
                  if (isDetail || goals.isEmpty)
                    const SizedBox(height: AppConstants.spaceSm),
                  for (final nutrient in nutrients.where(
                    (nutrient) => !energy.contains(nutrient),
                  ))
                    _NutrientRow(
                      nutrient: nutrient,
                      total: sumNutrient(entries, catalog, nutrient),
                      goal: goalFor(nutrient),
                      showDataStatus: isDetail,
                    ),
                ],
              )
            else
              for (final nutrient in nutrients)
                _NutrientRow(
                  nutrient: nutrient,
                  total: sumNutrient(entries, catalog, nutrient),
                  goal: goalFor(nutrient),
                  showDataStatus: isDetail,
                ),
            if (allNutrients)
              ExpansionTile(
                key: PageStorageKey<String>(
                  'other_nutrients_${mode.name}_${focus.name}',
                ),
                tilePadding: EdgeInsets.zero,
                shape: const Border(),
                collapsedShape: const Border(),
                title: Text(
                  'Rincian nutrisi lainnya',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                children: [
                  for (final nutrient in Nutrient.values.where(
                    (n) => !nutrients.contains(n) && !energy.contains(n),
                  ))
                    _NutrientRow(
                      nutrient: nutrient,
                      total: sumNutrient(entries, catalog, nutrient),
                      goal: goalFor(nutrient),
                      showDataStatus: isDetail,
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

IconData _nutrientIcon(Nutrient nutrient) => switch (nutrient) {
  Nutrient.calories => Icons.local_fire_department_rounded,
  Nutrient.protein => Icons.bolt_rounded,
  Nutrient.carbs => Icons.grain_rounded,
  Nutrient.fat => Icons.opacity,
  Nutrient.saturatedFat || Nutrient.transFat => Icons.water_drop_rounded,
  Nutrient.fiber => Icons.eco_rounded,
  Nutrient.sugar || Nutrient.addedSugar => Icons.bubble_chart_rounded,
  Nutrient.sodium => Icons.scatter_plot_rounded,
  Nutrient.cholesterol => Icons.favorite_outline,
  _ => Icons.spa_outlined,
};

Color _nutrientColor(Nutrient nutrient) => switch (nutrient) {
  Nutrient.calories || Nutrient.protein => Colors.orange.shade800,
  Nutrient.carbs || Nutrient.fat => Colors.amber.shade800,
  Nutrient.sugar ||
  Nutrient.addedSugar ||
  Nutrient.sodium => Colors.blue.shade700,
  Nutrient.cholesterol => Colors.red.shade700,
  _ => Colors.green.shade700,
};

class _NutrientDetail extends StatelessWidget {
  const _NutrientDetail({required this.nutrient, required this.total});
  final Nutrient nutrient;
  final NutrientTotal total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _nutrientColor(nutrient);
    final known = total.known > 0 || total.count == 0;
    final amount = known
        ? '${total.isComplete ? '' : '≥ '}${nutrientNumber(total.value)} ${nutrient.unit}'
        : 'Belum tersedia';
    return Semantics(
      child: ExcludeSemantics(
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Color.alphaBlend(
                  color.withAlpha(30),
                  theme.colorScheme.surface,
                ),
                borderRadius: BorderRadius.circular(AppConstants.radiusLg),
              ),
              child: Icon(_nutrientIcon(nutrient), color: color, size: 25),
            ),
            const SizedBox(height: 12),
            Text(
              nutrient.label,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppConstants.spaceXs),
            Text(
              amount,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NutrientRing extends StatelessWidget {
  const _NutrientRing({required this.nutrient, required this.total, this.goal});
  final Nutrient nutrient;
  final NutrientTotal total;
  final double? goal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final known = total.known > 0 || total.count == 0;
    final amount = known
        ? '${total.isComplete ? '' : '≥ '}${nutrientNumber(total.value)} ${nutrient.unit}'
        : 'Belum tersedia';
    final hasProgress = goal != null && (total.isComplete || total.count == 0);
    final color = nutrient.isLimit && goal != null && total.value > goal!
        ? theme.colorScheme.error
        : theme.colorScheme.primary;
    return Semantics(
      label:
          '${nutrient.label}: $amount. ${goal == null ? 'Tanpa target' : 'Target atau batas ${nutrientNumber(goal!)} ${nutrient.unit}'}. '
          '${total.isComplete ? '' : 'Data belum lengkap'}',
      child: ExcludeSemantics(
        child: Column(
          children: [
            SizedBox(
              width: 54,
              height: 54,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: hasProgress
                          ? (total.value / goal!).clamp(0.0, 1.0)
                          : 0,
                      strokeWidth: 4,
                      color: color,
                      backgroundColor: theme.colorScheme.outlineVariant
                          .withAlpha(110),
                    ),
                  ),
                  Icon(
                    _nutrientIcon(nutrient),
                    size: 25,
                    color: _nutrientColor(nutrient),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppConstants.spaceSm),
            Text(
              nutrient.label,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelLarge,
            ),
            const SizedBox(height: 2),
            Text(
              amount,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
            if (goal != null) ...[
              const SizedBox(height: AppConstants.spaceXs),
              Text(
                '${nutrient.isLimit ? 'Batas' : 'Target'}: '
                '${nutrientNumber(goal!)} ${nutrient.unit}',
                textAlign: TextAlign.center,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (hasProgress) ...[
                const SizedBox(height: AppConstants.spaceXs),
                Text(
                  '${(total.value / goal! * 100).round()}%',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (nutrient.isLimit && total.value > goal!)
                Text(
                  'Melebihi batas',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                )
              else if (!total.isComplete)
                Text(
                  'Data belum lengkap',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NutrientRow extends StatelessWidget {
  const _NutrientRow({
    required this.nutrient,
    required this.total,
    this.goal,
    this.showDataStatus = false,
  });
  final bool showDataStatus;
  final Nutrient nutrient;
  final NutrientTotal total;
  final double? goal;

  @override
  Widget build(BuildContext context) {
    final hasValue = total.known > 0 || total.count == 0;
    final prefix = total.isComplete ? '' : '≥ ';
    final text = hasValue
        ? '$prefix${nutrientNumber(total.value)} ${nutrient.unit}'
        : 'Belum tersedia';
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OptionIcon(
                icon: _nutrientIcon(nutrient),
                color: _nutrientColor(nutrient),
                size: 28,
              ),
              const SizedBox(width: AppConstants.spaceSm),
              Expanded(
                child: Text(nutrient.label, style: theme.textTheme.titleSmall),
              ),
              const SizedBox(width: AppConstants.spaceSm + 4),
              Expanded(
                child: Text(
                  text,
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          if (goal != null) ...[
            const SizedBox(height: AppConstants.spaceSm),
            if (total.isComplete || total.count == 0)
              LinearProgressIndicator(
                value: (total.value / goal!).clamp(0.0, 1.0),
                minHeight: 6,
                borderRadius: BorderRadius.circular(AppConstants.radiusDefault),
                backgroundColor: theme.colorScheme.outlineVariant.withAlpha(
                  110,
                ),
                color: nutrient.isLimit && total.value > goal!
                    ? theme.colorScheme.error
                    : theme.colorScheme.primary,
              ),
            const SizedBox(height: AppConstants.spaceXs + 2),
            Text(
              '${nutrient.isLimit ? 'Batas' : 'Target'}: '
              '${nutrientNumber(goal!)} ${nutrient.unit} • ${_status()}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: nutrient.isLimit && total.value > goal!
                    ? theme.colorScheme.error
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _status() {
    if (total.count == 0) return 'Belum dicatat';
    if (nutrient.isLimit && total.value > goal!) {
      return 'Melebihi batas pilihan';
    }
    if (!total.isComplete) return 'Data belum lengkap';
    if (nutrient.isLimit) return 'Dalam batas pilihan';
    return total.value >= goal! ? 'Target pilihan tercapai' : 'Belum tercapai';
  }
}

class NutritionTrend extends StatelessWidget {
  const NutritionTrend({
    required this.entries,
    required this.meals,
    required this.date,
    super.key,
  });
  final List<PlannedMeal> entries;
  final List<Meal> meals;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final catalog = {for (final m in meals) m.id: m};
    final monday = mondayOf(date);
    final eaten = <double>[];
    for (var d = 0; d < 7; d++) {
      final daily = mealsOnDay(entries, calendarDay(monday, d));
      eaten.add(
        sumNutrient(
          daily.where((e) => e.isEaten),
          catalog,
          Nutrient.calories,
        ).value,
      );
    }
    final maxValue = eaten.fold<double>(1, (a, b) => a > b ? a : b);
    final colors = EditorialTheme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      color: colors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        side: BorderSide(color: colors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tren energi minggu ini',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppConstants.spaceXs),
            const Text('Energi dari menu yang tercatat dimakan'),
            const SizedBox(height: AppConstants.spaceMd),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var d = 0; d < 7; d++)
                  Expanded(
                    child: Semantics(
                      label:
                          '${shortDays[d]}: ${eaten[d].round()} kkal tercatat',
                      child: Column(
                        children: [
                          SizedBox(
                            height: 100,
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: Container(
                                width: 14,
                                height: eaten[d] / maxValue * 96,
                                color: colors.green,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppConstants.spaceSm),
                          Text(shortDays[d], maxLines: 1),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
