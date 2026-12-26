// Owner: Gilbert | FR: FR-17, FR-20
// Modal bottom sheet untuk meninjau & mengubah tanggal kadaluarsa tiap bahan
// sebelum dipindahkan dari Belanja ke Pantry.

import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/utils/formatters.dart';
import 'package:budget_bites/core/widgets/asset_image.dart';
import 'package:budget_bites/features/grocery/models/grocery_item.dart';
import 'package:flutter/material.dart';

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

String _formatQty(double value) {
  if (!value.isFinite) return '0';
  final rounded = (value * 1000).round() / 1000;
  if (rounded == rounded.roundToDouble()) {
    return rounded.round().toString();
  }
  return rounded
      .toStringAsFixed(3)
      .replaceAll(RegExp(r'0+$'), '')
      .replaceAll(RegExp(r'\.$'), '');
}

String _relativeDaysLabel(DateTime expiry, DateTime today) {
  final diff = DateTime.utc(
    expiry.year,
    expiry.month,
    expiry.day,
  ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
  if (diff == 0) return 'Hari ini';
  if (diff > 0) return '+$diff hari';
  return '$diff hari';
}

/// Bottom sheet konfirmasi tanggal kadaluarsa sebelum checkout Belanja -> Pantry.
class GroceryExpirySheet extends StatefulWidget {
  const GroceryExpirySheet({
    required this.items,
    required this.today,
    required this.initialExpiryFor,
    super.key,
  });

  final List<GroceryItem> items;
  final DateTime today;
  final DateTime Function(GroceryItem item) initialExpiryFor;

  @override
  State<GroceryExpirySheet> createState() => _GroceryExpirySheetState();
}

class _GroceryExpirySheetState extends State<GroceryExpirySheet> {
  late final Map<String, DateTime> _expiries;

  @override
  void initState() {
    super.initState();
    _expiries = {
      for (final item in widget.items)
        item.id: _dateOnly(widget.initialExpiryFor(item)),
    };
  }

  Future<void> _pickDate(GroceryItem item) async {
    final today = _dateOnly(widget.today);
    final current = _expiries[item.id] ?? today;
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(today.year - 2),
      lastDate: DateTime(today.year + 5),
    );
    if (!mounted || picked == null) return;
    setState(() {
      _expiries[item.id] = _dateOnly(picked);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final today = _dateOnly(widget.today);

    return Align(
      alignment: Alignment.bottomCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Container(
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: colors.surfaceContainerLowest,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppConstants.spaceMd,
                0,
                AppConstants.spaceMd,
                AppConstants.spaceMd,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      margin: const EdgeInsets.only(top: 10, bottom: 16),
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colors.outlineVariant,
                        borderRadius: BorderRadius.circular(
                          AppConstants.radiusFull,
                        ),
                      ),
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          Icons.calendar_month_outlined,
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(width: AppConstants.spaceMd),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Atur tanggal kadaluarsa',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: colors.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Perkiraan awal otomatis diisi. Sesuaikan '
                              'dengan label kemasan sebelum masuk Pantry.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        tooltip: 'Tutup',
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppConstants.spaceMd),
                  for (var i = 0; i < widget.items.length; i++) ...[
                    if (i > 0) const SizedBox(height: AppConstants.spaceSm),
                    _buildItemCard(widget.items[i], today, theme, colors),
                  ],
                  const SizedBox(height: AppConstants.spaceMd),
                  Wrap(
                    alignment: WrapAlignment.end,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(
                            0,
                            AppConstants.minTouchTarget,
                          ),
                        ),
                        child: const Text('Batal'),
                      ),
                      FilledButton.icon(
                        onPressed: () =>
                            Navigator.of(context)
                                .pop(Map<String, DateTime>.of(_expiries)),
                        icon: const Icon(Icons.check_rounded, size: 18),
                        label: Text(
                          'Simpan ke Pantry (${widget.items.length})',
                        ),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(
                            0,
                            AppConstants.minTouchTarget,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildItemCard(
    GroceryItem item,
    DateTime today,
    ThemeData theme,
    ColorScheme colors,
  ) {
    final expiry = _expiries[item.id] ?? today;
    final relative = _relativeDaysLabel(expiry, today);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AssetImageWithFallback(
                assetPath: item.imageAsset,
                width: 40,
                height: 40,
                fallbackIcon: Icons.inventory_2_outlined,
                borderRadius: BorderRadius.circular(AppConstants.radiusDefault),
              ),
              const SizedBox(width: AppConstants.spaceMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${_formatQty(item.quantity)} ${item.unit}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spaceSm),
          Tooltip(
            message: 'Ubah tanggal kadaluarsa ${item.name}',
            child: OutlinedButton.icon(
              onPressed: () => _pickDate(item),
              icon: const Icon(Icons.calendar_month_outlined, size: 18),
              label: Text('${shortIndonesianDate(expiry)} ($relative)'),
              style: OutlinedButton.styleFrom(
                alignment: Alignment.centerLeft,
                minimumSize: const Size(0, AppConstants.minTouchTarget),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<Map<String, DateTime>?> showGroceryExpirySheet(
  BuildContext context, {
  required List<GroceryItem> items,
  required DateTime today,
  required DateTime Function(GroceryItem item) initialExpiryFor,
}) {
  return showModalBottomSheet<Map<String, DateTime>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    showDragHandle: false,
    builder: (_) => GroceryExpirySheet(
      items: items,
      today: today,
      initialExpiryFor: initialExpiryFor,
    ),
  );
}
