import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/theme/editorial_theme.dart';
import 'package:budget_bites/features/pantry/logic/pantry_expiry.dart';
import 'package:budget_bites/features/pantry/models/pantry_item.dart';
import 'package:budget_bites/features/pantry/widgets/pantry_item_tile.dart';
import 'package:flutter/material.dart';

class PantryPriorityCard extends StatelessWidget {
  const PantryPriorityCard({
    required this.items,
    required this.today,
    this.onOpenPantry,
    super.key,
  });
  final List<PantryItem> items;
  final DateTime today;
  final VoidCallback? onOpenPantry;

  @override
  Widget build(BuildContext context) {
    final colors = EditorialTheme.of(context);
    final due = priorityPantryItems(items, today);
    final soon = due
        .where((item) => expiryDays(item.expiryDate, today) >= 0)
        .toList();
    final expired = due
        .where((item) => expiryDays(item.expiryDate, today) < 0)
        .toList();
    final priority = [...soon, ...expired];
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                soon.isEmpty && expired.isNotEmpty
                    ? 'Bahan kedaluwarsa'
                    : 'Mendekati kedaluwarsa',
                style: colors.theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.ink,
                ),
              ),
            ),
            if (onOpenPantry != null)
              TextButton(
                onPressed: onOpenPantry,
                child: Text(
                  'Buka pantry',
                  style: colors.theme.textTheme.labelMedium?.copyWith(
                    color: colors.green,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppConstants.spaceSm + 4),
        if (priority.isEmpty)
          Container(
            padding: const EdgeInsets.all(AppConstants.spaceMd),
            decoration: BoxDecoration(
              color: colors.soft,
              borderRadius: BorderRadius.circular(AppConstants.radiusLg),
            ),
            child: const Text('Belum ada bahan yang mendekati kedaluwarsa.'),
          )
        else ...[
          Text(
            '${soon.length} mendekati kedaluwarsa • ${expired.length} kedaluwarsa',
            style: colors.theme.textTheme.bodySmall?.copyWith(
              color: colors.muted,
            ),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final item in priority) ...[
                  SizedBox(
                    width: 144.0 * scale.clamp(1.0, 1.6),
                    child: PantryItemTile(
                      item: item,
                      today: today,
                      compact: true,
                      onTap: onOpenPantry,
                    ),
                  ),
                  const SizedBox(width: AppConstants.spaceSm + 4),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
