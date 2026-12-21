import 'package:budget_bites/features/pantry/models/pantry_item.dart';

const pantryExpiryWarningDays = 3;

int expiryDays(DateTime expiry, DateTime today) => DateTime.utc(
  expiry.year,
  expiry.month,
  expiry.day,
).difference(DateTime.utc(today.year, today.month, today.day)).inDays;

List<PantryItem> stockedPantryItems(Iterable<PantryItem> items) =>
    items.where((item) => item.quantity.isFinite && item.quantity > 0).toList();

List<PantryItem> priorityPantryItems(
  Iterable<PantryItem> items,
  DateTime today,
) =>
    stockedPantryItems(items)
        .where(
          (item) =>
              expiryDays(item.expiryDate, today) <= pantryExpiryWarningDays,
        )
        .toList()
      ..sort((a, b) {
        final date = a.expiryDate.compareTo(b.expiryDate);
        return date == 0 ? a.name.compareTo(b.name) : date;
      });

enum PantryExpiryFilter { all, fresh, expiringSoon, expired }

bool isPantryItemExpired(PantryItem item, DateTime today) {
  return expiryDays(item.expiryDate, today) < 0;
}

bool isPantryItemExpiringSoon(PantryItem item, DateTime today) {
  final days = expiryDays(item.expiryDate, today);

  return days >= 0 && days <= pantryExpiryWarningDays;
}

List<PantryItem> usablePantryItems(Iterable<PantryItem> items, DateTime today) {
  return items.where((item) {
    return item.quantity > 0 && !isPantryItemExpired(item, today);
  }).toList();
}

List<PantryItem> expiredPantryItems(
  Iterable<PantryItem> items,
  DateTime today,
) {
  return items.where((item) {
    return item.quantity > 0 && isPantryItemExpired(item, today);
  }).toList();
}

List<PantryItem> expiringSoonPantryItems(
  Iterable<PantryItem> items,
  DateTime today,
) {
  return items.where((item) {
    return item.quantity > 0 && isPantryItemExpiringSoon(item, today);
  }).toList()..sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
}

bool matchesPantryExpiryFilter(
  PantryItem item,
  DateTime today,
  PantryExpiryFilter filter,
) {
  final days = expiryDays(item.expiryDate, today);

  switch (filter) {
    case PantryExpiryFilter.all:
      return true;

    case PantryExpiryFilter.fresh:
      return days > pantryExpiryWarningDays;

    case PantryExpiryFilter.expiringSoon:
      return isPantryItemExpiringSoon(item, today);

    case PantryExpiryFilter.expired:
      return days < 0;
  }
}
