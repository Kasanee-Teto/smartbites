// Owner: Gilbert | FR-14, FR-16
import 'package:budget_bites/core/constants/app_constants.dart';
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
    this.onPackChanged,
    this.onEditPrice,
  });
  final GroceryItem item;
  final VoidCallback? onToggle;
  final VoidCallback? onDismissed;
  final bool canSelect;
  final ValueChanged<int>? onPackChanged;
  final VoidCallback? onEditPrice;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final c = t.colorScheme;
    final selected = item.isChecked;
    final enabled = onToggle != null && (selected || canSelect);
    final quantity = item.quantity == item.quantity.roundToDouble()
        ? item.quantity.toInt().toString()
        : item.quantity.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: selected ? c.surfaceContainerLow : c.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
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
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusMd,
                      ),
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
            const SizedBox(height: AppConstants.spaceSm + 2),
            Text(
              item.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: t.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppConstants.spaceXs),
            Text(
              '$quantity ${item.unit}${item.packCount > 1 ? ' · ${item.packCount} paket' : ''}',
              style: t.textTheme.bodySmall?.copyWith(color: c.onSurfaceVariant),
            ),
            const SizedBox(height: AppConstants.spaceSm),
            Text(
              item.price <= 0 ? 'Harga belum diisi' : formatRupiah(item.price),
              style: t.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppConstants.spaceMd + 4),
            if (selected &&
                onPackChanged != null &&
                (item.price > 0 || onEditPrice == null))
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton.filledTonal(
                    tooltip: 'Kurangi ${item.name}',
                    onPressed: () => onPackChanged!(item.packCount - 1),
                    icon: const Icon(Icons.remove, size: 18),
                  ),
                  Expanded(
                    child: Text(
                      '${item.packCount}',
                      textAlign: TextAlign.center,
                      style: t.textTheme.labelLarge,
                    ),
                  ),
                  IconButton.filled(
                    tooltip: 'Tambah ${item.name}',
                    onPressed: item.packCount < 99
                        ? () => onPackChanged!(item.packCount + 1)
                        : null,
                    icon: const Icon(Icons.add, size: 18),
                  ),
                ],
              )
            else if (item.price <= 0 && onEditPrice != null)
              TextButton.icon(
                onPressed: onEditPrice,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: Text(
                  'Isi harga',
                  style: t.textTheme.labelMedium?.copyWith(color: c.primary),
                ),
              )
            else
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
                        borderRadius: BorderRadius.circular(
                          AppConstants.radiusMd,
                        ),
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
