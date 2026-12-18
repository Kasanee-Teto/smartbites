import 'package:budget_bites/features/pantry/widgets/pantry_priority_card.dart';
import 'package:budget_bites/navigation/data/mock_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('priority uses stocked items, calendar boundaries and the earliest two dates', () {
    final base = mockPantryItems.first;
    final today = DateTime(2026, 12, 31, 23, 59);
    final items = [
      base.copyWith(id: 'later', expiryDate: DateTime(2027, 1, 4)),
      base.copyWith(id: 'empty', quantity: 0, expiryDate: DateTime(2026)),
      base.copyWith(id: 'soon', expiryDate: DateTime(2027, 1, 3, 23, 59)),
      base.copyWith(id: 'past', expiryDate: DateTime(2026, 12, 30)),
      base.copyWith(id: 'today', expiryDate: DateTime(2026, 12, 31)),
    ];
    expect(priorityPantryItems(items, today).map((item) => item.id), [
      'past',
      'today',
    ]);
    expect(
      priorityPantryItems(items.take(3).toList(), today).map((item) => item.id),
      ['soon'],
    );
    expect(items.first.id, 'later');
  });
}
