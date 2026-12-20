// Owner: Gilbert | FR-18..FR-21
import 'package:budget_bites/core/theme/editorial_theme.dart';
import 'package:budget_bites/core/utils/formatters.dart';
import 'package:budget_bites/core/widgets/asset_image.dart';
import 'package:budget_bites/features/pantry/models/pantry_item.dart';
import 'package:flutter/material.dart';

class DiscardItemSheet extends StatefulWidget {
  const DiscardItemSheet({
    required this.item,
    super.key,
  });

  final PantryItem item;

  static Future<bool?> show(
    BuildContext context,
    PantryItem item,
  ) {
    final colors = EditorialTheme.of(context);

    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (_) => DiscardItemSheet(item: item),
    );
  }

  @override
  State<DiscardItemSheet> createState() =>
      _DiscardItemSheetState();
}

class _DiscardItemSheetState
    extends State<DiscardItemSheet> {
  bool _buyAgain = false;

  @override
  Widget build(BuildContext context) {
    final colors = EditorialTheme.of(context);
    final theme = colors.theme;
    final c = theme.colorScheme;
    final item = widget.item;

    final quantity = item.quantity
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'\.?0+$'), '');

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          20,
          4,
          20,
          24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: c.errorContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.delete_outline_rounded,
                    color: c.onErrorContainer,
                    size: 26,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Buang bahan?',
                        style: colors.heading(),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Bahan sudah melewati tanggal '
                        'kadaluwarsa',
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(
                          color: colors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.soft,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                children: [
                  AssetImageWithFallback(
                    assetPath: item.imageAsset,
                    width: 72,
                    height: 72,
                    fallbackIcon:
                        Icons.inventory_2_outlined,
                    borderRadius:
                        BorderRadius.circular(12),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: theme.textTheme.titleSmall
                              ?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colors.ink,
                          ),
                        ),

                        const SizedBox(height: 4),

                        Text(
                          '$quantity ${item.unit}',
                          style: theme.textTheme.bodySmall
                              ?.copyWith(
                            color: colors.muted,
                          ),
                        ),

                        const SizedBox(height: 4),

                        Text(
                          shortIndonesianDate(
                            item.expiryDate,
                          ),
                          style: theme.textTheme.bodySmall
                              ?.copyWith(
                            color: c.error,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            _detailRow(
              context,
              label: 'Alasan pembuangan',
              value: 'Kadaluwarsa',
            ),

            const SizedBox(height: 12),

            _detailRow(
              context,
              label: 'Estimasi kerugian',
              value: item.unitPrice > 0
                  ? formatRupiah(item.price)
                  : 'Tidak diketahui',
              valueColor: c.error,
            ),

            const SizedBox(height: 16),

            Divider(color: colors.border),

            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity:
                  ListTileControlAffinity.leading,
              activeColor: colors.green,
              value: _buyAgain,
              onChanged: (value) {
                setState(() {
                  _buyAgain = value ?? false;
                });
              },
              title: Text(
                'Tambahkan ke daftar belanja',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                'Beli kembali bahan',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.muted,
                ),
              ),
            ),

            const SizedBox(height: 12),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.soft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: colors.green,
                    size: 18,
                  ),

                  const SizedBox(width: 8),

                  Expanded(
                    child: Text(
                      'Bahan akan dikeluarkan dari pantry '
                      'dan dicatat dalam riwayat '
                      'sisa makanan',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(
                        color: colors.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            FilledButton.icon(
              onPressed: () {
                Navigator.of(context).pop(_buyAgain);
              },
              icon: const Icon(
                Icons.delete_outline_rounded,
                size: 18,
              ),
              label: const Text('Buang dan catat'),
              style: FilledButton.styleFrom(
                backgroundColor: c.error,
                foregroundColor: c.onError,
                minimumSize: const Size(0, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 8),

            OutlinedButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 48),
                foregroundColor: colors.ink,
                side: BorderSide(color: colors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Batal'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(
    BuildContext context, {
    required String label,
    required String value,
    Color? valueColor,
  }) {
    final colors = EditorialTheme.of(context);
    final theme = colors.theme;

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.muted,
            ),
          ),
        ),

        const SizedBox(width: 12),

        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: valueColor ?? colors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
