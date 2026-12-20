import 'package:budget_bites/features/pantry/models/pantry_item.dart';

/// Values the remaining stock for each ingredient across its pantry batches.
/// A missing batch price leaves the ingredient's total unknown.
List<({String name, int? price})> pantryStockValues(
  Iterable<PantryItem> items,
) {
  final grouped = <String, ({String name, int? price})>{};
  for (final item in items) {
    if (!item.quantity.isFinite || item.quantity <= 0) continue;
    final name = item.name.trim();
    final key = name.toLowerCase();
    final previous = grouped[key];
    final known = item.unitPrice.isFinite && item.unitPrice > 0;
    grouped[key] = (
      name: previous?.name ?? name,
      price: known && (previous == null || previous.price != null)
          ? (previous?.price ?? 0) + item.price
          : null,
    );
  }
  return grouped.values.toList();
}
