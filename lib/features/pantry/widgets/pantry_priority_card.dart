import 'package:budget_bites/core/theme/editorial_theme.dart';
import 'package:budget_bites/core/utils/formatters.dart';
import 'package:budget_bites/features/pantry/models/pantry_item.dart';
import 'package:flutter/material.dart';

/// Earliest recorded dates among stocked items due within three calendar days.
/// Past dates stay visible; a pantry record does not establish food safety.
List<PantryItem> priorityPantryItems(List<PantryItem> items, DateTime today) {
  final end = DateTime(today.year, today.month, today.day + 4);
  return (items
          .where((item) => item.quantity > 0 && item.expiryDate.isBefore(end))
          .toList()
        ..sort((a, b) {
          final date = a.expiryDate.compareTo(b.expiryDate);
          return date == 0 ? a.name.compareTo(b.name) : date;
        }))
      .take(2)
      .toList();
}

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
    final priority = priorityPantryItems(items, today);
    final day = DateTime(today.year, today.month, today.day);
    final expired = priority
        .where((item) => item.expiryDate.isBefore(day))
        .length;
    final subtitle = priority.isEmpty
        ? 'Belum ada bahan yang perlu diprioritaskan'
        : expired == priority.length
        ? '${priority.length} bahan melewati tanggal kadaluwarsa'
        : expired == 0
        ? '${priority.length} bahan mendekati tanggal kadaluwarsa'
        : '${priority.length} bahan perlu diperiksa lagi tanggalnya';
    return Material(
      color: colors.soft,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpenPantry,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: colors.sage,
                    child: Icon(
                      Icons.kitchen_outlined,
                      color: colors.green,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Prioritas pantry',
                          style: TextStyle(
                            color: colors.green,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: TextStyle(color: colors.muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (priority.isNotEmpty) ...[
                const SizedBox(height: 20),
                Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: colors.border),
                  ),
                  child: Table(
                    columnWidths: const {
                      0: FlexColumnWidth(),
                      1: FlexColumnWidth(1.25),
                    },
                    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                    border: TableBorder(
                      horizontalInside: BorderSide(color: colors.border),
                    ),
                    children: [
                      TableRow(
                        decoration: BoxDecoration(color: colors.sage),
                        children: [
                          _cell('Bahan', colors.green, header: true),
                          _cell(
                            'Tanggal kadaluwarsa',
                            colors.green,
                            right: true,
                            header: true,
                          ),
                        ],
                      ),
                      for (final item in priority)
                        TableRow(
                          decoration: BoxDecoration(color: colors.soft),
                          children: [
                            _cell(item.name, colors.green),
                            _cell(
                              shortIndonesianDate(item.expiryDate),
                              colors.green,
                              right: true,
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: onOpenPantry,
                  style: TextButton.styleFrom(
                    foregroundColor: colors.green,
                    minimumSize: const Size(48, 48),
                    padding: EdgeInsets.zero,
                  ),
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.arrow_forward, size: 18),
                  label: const Text(
                    'Buka pantry',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cell(
    String text,
    Color color, {
    bool right = false,
    bool header = false,
  }) => Padding(
    padding: const EdgeInsets.all(12),
    child: Semantics(
      header: header,
      child: Text(
        text,
        textAlign: right ? TextAlign.right : TextAlign.left,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: header ? FontWeight.w700 : FontWeight.w400,
        ),
      ),
    ),
  );
}
