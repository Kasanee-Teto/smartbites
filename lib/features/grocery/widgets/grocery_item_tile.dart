// Owner: Gilbert | FR-14, FR-16
import 'package:budget_bites/core/utils/formatters.dart';
import 'package:budget_bites/core/widgets/asset_image.dart';
import 'package:budget_bites/features/grocery/models/grocery_item.dart';
import 'package:flutter/material.dart';

class GroceryItemTile extends StatelessWidget {
  const GroceryItemTile({
    required this.item,
    required this.onToggle,
    super.key,
    this.onDismissed,
    this.canSelect = true,
  });
  final GroceryItem item;
  final VoidCallback? onToggle;
  final VoidCallback? onDismissed;
  final bool canSelect;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final c = t.colorScheme;
    final selected = item.isChecked;
    final enabled = onToggle != null && (selected || canSelect);
    final quantity = item.quantity == item.quantity.roundToDouble()
        ? item.quantity.toInt().toString()
        : item.quantity.toString();
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: selected ? c.surfaceContainerLow : c.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: selected ? c.primary : c.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 96,
                  child: ExcludeSemantics(
                    child: AssetImageWithFallback(
                      assetPath: item.imageAsset,
                      width: double.infinity,
                      height: 96,
                      fallbackIcon: Icons.shopping_basket_outlined,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                if (onDismissed != null)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: IconButton(
                      tooltip: 'Hapus ${item.name}',
                      onPressed: onDismissed,
                      style: IconButton.styleFrom(
                        backgroundColor: c.surfaceContainerLowest,
                      ),
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              item.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: t.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '$quantity ${item.unit}',
              style: t.textTheme.bodySmall?.copyWith(color: c.onSurfaceVariant),
            ),
            const Spacer(),
            Text(
              item.price <= 0 ? 'Harga belum diisi' : formatRupiah(item.price),
              style: t.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    selected
                        ? 'Dipilih'
                        : !canSelect
                        ? (item.price <= 0
                              ? 'Harga diperlukan'
                              : 'Dana tidak cukup')
                        : '',
                    style: t.textTheme.labelSmall?.copyWith(
                      color: selected ? c.primary : c.error,
                    ),
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: selected
                      ? 'Batalkan pilihan ${item.name}'
                      : 'Pilih ${item.name}',
                  onPressed: enabled ? onToggle : null,
                  style: IconButton.styleFrom(
                    backgroundColor: selected
                        ? c.primary
                        : c.surfaceContainerHigh,
                    foregroundColor: selected ? c.onPrimary : c.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: Icon(
                    selected ? Icons.check_rounded : Icons.add_rounded,
                    size: 20,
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
