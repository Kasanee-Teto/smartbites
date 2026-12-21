import 'package:budget_bites/features/pantry/logic/pantry_expiry.dart';
import 'package:budget_bites/features/pantry/widgets/pantry_priority_card.dart';
import 'package:budget_bites/navigation/data/mock_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Home preview shows recorded dates, full counts and upcoming items first',
    (tester) async {
      final today = DateTime(2026, 12, 20);
      final items = [
        mockPantryItems[0].copyWith(expiryDate: DateTime(2026, 12, 19)),
        mockPantryItems[1].copyWith(expiryDate: DateTime(2026, 12, 22)),
        mockPantryItems[2].copyWith(expiryDate: today),
        mockPantryItems[3].copyWith(expiryDate: DateTime(2026, 12, 24)),
      ];
      var opened = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PantryPriorityCard(
              items: items,
              today: today,
              onOpenPantry: () => opened = true,
            ),
          ),
        ),
      );
      expect(
        find.text('2 mendekati kedaluwarsa • 1 kedaluwarsa'),
        findsOneWidget,
      );
      expect(find.text('Hari ini'), findsOneWidget);
      expect(find.text('Sisa 2 hari'), findsOneWidget);
      expect(find.text('Kedaluwarsa'), findsOneWidget);
      expect(find.text('22 Des 2026'), findsOneWidget);
      expect(find.text('Wortel'), findsNothing);
      expect(
        tester.getTopLeft(find.text('Bayam Segar')).dx,
        lessThan(tester.getTopLeft(find.text('Telur Ayam')).dx),
      );
      await tester.tap(find.text('Buka pantry'));
      expect(opened, isTrue);
    },
  );
  test('priority uses every stocked item due within three calendar days', () {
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
      'soon',
    ]);
    expect(
      priorityPantryItems(items.take(3).toList(), today).map((item) => item.id),
      ['soon'],
    );
    expect(items.first.id, 'later');
  });
}
