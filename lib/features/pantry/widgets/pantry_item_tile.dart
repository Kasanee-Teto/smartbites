// Owner: Gilbert | FR-18..FR-21
import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/theme/editorial_theme.dart';
import 'package:budget_bites/core/utils/formatters.dart';
import 'package:budget_bites/core/widgets/asset_image.dart';
import 'package:budget_bites/features/pantry/logic/pantry_expiry.dart';
import 'package:budget_bites/features/pantry/models/pantry_item.dart';
import 'package:flutter/material.dart';

class PantryItemTile extends StatelessWidget {
  const PantryItemTile({
    required this.item,
    required this.today,
    this.compact = false,
    this.onTap,
    this.onDiscard,
    super.key,
  });

  final PantryItem item;
  final DateTime today;
  final bool compact;
  final VoidCallback? onTap;
  final VoidCallback? onDiscard;

  @override
  Widget build(BuildContext context) {
    final colors = EditorialTheme.of(context);
    final theme = colors.theme;
    final c = theme.colorScheme;

    final days = expiryDays(item.expiryDate, today);
    final isExpired = days < 0;
    final isExpiringSoon = isPantryItemExpiringSoon(item, today);

    final status = isExpired
        ? 'Kedaluwarsa'
        : days == 0
        ? 'Hari ini'
        : 'Sisa $days hari';

    final accent = isExpired
        ? c.error
        : isExpiringSoon
        ? c.secondary
        : colors.green;

    final quantity = item.quantity
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'\.?0+$'), '');

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: colors.soft,
            borderRadius: BorderRadius.circular(AppConstants.radiusLg),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Quantity badge
              Align(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: colors.sage,
                    borderRadius: BorderRadius.circular(AppConstants.radiusXl),
                  ),
                  child: Text(
                    '$quantity ${item.unit}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.green,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: AppConstants.spaceSm),

              // Ingredient image
              AssetImageWithFallback(
                assetPath: item.imageAsset,
                width: double.infinity,
                height: compact ? 72 : 96,
                fallbackIcon: Icons.inventory_2_outlined,
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
              ),

              const SizedBox(height: AppConstants.spaceSm + 2),

              // Progress bar only for non-expired items
              if (!isExpired) ...[
                ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: (days / 14).clamp(0.0, 1.0),
                    minHeight: 4,
                    borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                    color: accent,
                    backgroundColor: colors.border,
                  ),
                ),
                const SizedBox(height: AppConstants.spaceSm),
              ],

              // Expiration status
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isExpired
                        ? Icons.error_outline_rounded
                        : isExpiringSoon
                        ? Icons.schedule_rounded
                        : Icons.check_circle_outline_rounded,
                    size: 14,
                    color: accent,
                  ),
                  const SizedBox(width: AppConstants.spaceXs),
                  Flexible(
                    child: Text(
                      status,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),

              if (isExpired && !compact && onDiscard != null) ...[
                const SizedBox(height: AppConstants.spaceSm + 2),

                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: onDiscard,
                    icon: const Icon(Icons.delete_outline_rounded, size: 17),
                    label: const Text('Buang bahan'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.ink,
                      disabledForegroundColor: colors.muted,
                      backgroundColor: Colors.transparent,
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 10,
                      ),
                      side: BorderSide(color: colors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      textStyle: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: AppConstants.spaceSm + 2),

        // Ingredient name
        Text(
          item.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: AppConstants.spaceXs),

        // Expiration date
        Text(
          shortIndonesianDate(item.expiryDate),
          style: theme.textTheme.bodySmall?.copyWith(color: colors.muted),
        ),

        // Ingredient price
        if (!compact) ...[
          const SizedBox(height: AppConstants.spaceXs),
          Text(
            item.unitPrice > 0
                ? formatRupiah(item.price)
                : 'Harga belum tersedia',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.green,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );

    if (onTap == null) return content;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        child: content,
      ),
    );
  }
}
