import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/theme/editorial_theme.dart';
import 'package:budget_bites/core/utils/formatters.dart';
import 'package:budget_bites/features/meals/logic/budget_status.dart';
import 'package:budget_bites/features/meals/logic/meal_planning.dart';
import 'package:flutter/material.dart';

class WeeklyPlanSummary extends StatelessWidget {
  const WeeklyPlanSummary({
    required this.cost,
    required this.budget,
    required this.count,
    super.key,
  });
  final int cost;
  final int budget;
  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = EditorialTheme.of(context);
    final status = budgetStatus(cost, budget);
    final ratio = budget > 0 ? cost / budget : 0.0;
    final accent = status == BudgetStatus.melebihi
        ? colors.theme.colorScheme.error
        : colors.green;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Rencana anggaran minggu ini',
          style: TextStyle(
            color: colors.green,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppConstants.spaceSm),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 4,
          children: [
            Text(
              formatRupiah(cost),
              style: TextStyle(
                color: accent,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            Text(
              budget > 0
                  ? 'dari ${formatRupiah(budget)}'
                  : 'Anggaran belum diatur',
              style: TextStyle(color: colors.muted, fontSize: 13),
            ),
          ],
        ),
        const SizedBox(height: AppConstants.spaceSm + 4),
        LinearProgressIndicator(
          value: ratio.clamp(0.0, 1.0),
          minHeight: 6,
          borderRadius: BorderRadius.circular(AppConstants.radiusDefault),
          color: accent,
          backgroundColor: colors.sage,
        ),
        const SizedBox(height: AppConstants.spaceSm + 4),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          runSpacing: 4,
          children: [
            Text(
              '$count menu direncanakan',
              style: TextStyle(color: colors.muted, fontSize: 12),
            ),
            if (budget > 0)
              Text(
                '${(ratio * 100).round()}% terpakai',
                style: TextStyle(
                  color: accent,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppConstants.spaceMd),
      ],
    );
  }
}

class PlanDateStrip extends StatelessWidget {
  const PlanDateStrip({
    required this.date,
    required this.spacing,
    required this.onPick,
    required this.onPrevious,
    required this.onNext,
    required this.onSelect,
    super.key,
  });
  final DateTime date;
  final double spacing;
  final VoidCallback onPick;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = EditorialTheme.of(context);
    final monday = mondayOf(date);
    final selectedColor = colors.green;
    final selectedText = colors.dark ? colors.background : Colors.white;
    return Column(
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Periode sebelumnya',
              onPressed: onPrevious,
              color: colors.green,
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: TextButton(
                onPressed: onPick,
                style: TextButton.styleFrom(
                  foregroundColor: colors.ink,
                  minimumSize: const Size(48, 48),
                ),
                child: Text(
                  shortIndonesianDate(date),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Periode berikutnya',
              onPressed: onNext,
              color: colors.green,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        const SizedBox(height: AppConstants.spaceSm + 4),
        LayoutBuilder(
          builder: (context, constraints) {
            const targetWidth = 48.0 * 7;
            final gap = constraints.maxWidth >= targetWidth
                ? ((constraints.maxWidth - targetWidth) / 6).clamp(0.0, spacing)
                : spacing;
            final minWidth = targetWidth + gap * 6;
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: constraints.maxWidth < minWidth
                    ? minWidth
                    : constraints.maxWidth,
                child: Row(
                  spacing: gap,
                  children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(
                        child: Semantics(
                          button: true,
                          selected: date.weekday == i + 1,
                          label:
                              '${shortDays[i]} ${mealDateLabel(calendarDay(monday, i))}',
                          child: InkWell(
                            onTap: () => onSelect(calendarDay(monday, i)),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 52),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: date.weekday == i + 1
                                    ? selectedColor
                                    : null,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    shortDays[i],
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: date.weekday == i + 1
                                          ? selectedText
                                          : colors.muted,
                                    ),
                                  ),
                                  const SizedBox(height: AppConstants.spaceXs),
                                  Text(
                                    '${calendarDay(monday, i).day}',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: date.weekday == i + 1
                                          ? selectedText
                                          : colors.ink,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
