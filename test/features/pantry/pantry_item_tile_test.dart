import 'package:budget_bites/features/pantry/logic/pantry_expiry.dart';
import 'package:budget_bites/features/pantry/widgets/pantry_item_tile.dart';
import 'package:budget_bites/navigation/data/mock_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'seeded pantry records contain photos and proportional stock values',
    () {
      for (final item in mockPantryItems) {
        expect(item.imageAsset, isNotEmpty);
        expect(item.unitPrice, greaterThan(0));
        expect(item.price, greaterThan(0));
        expect(item.copyWith(quantity: 0).price, 0);
      }
    },
  );

  test('expiry compares calendar dates including today and year rollover', () {
    final today = DateTime(2026, 12, 31, 23, 59);
    expect(expiryDays(DateTime(2026, 12, 30), today), -1);
    expect(expiryDays(DateTime(2026, 12, 31), today), 0);
    expect(expiryDays(DateTime(2027, 1, 3), today), 3);
    expect(expiryDays(DateTime(2027, 1, 4), today), 4);
  });

  testWidgets(
    'inventory card displays quantity, price, photo and expiry with no editing',
    (tester) async {
      final today = DateTime(2026, 12, 20);
      final item = mockPantryItems.first.copyWith(
        expiryDate: DateTime(2026, 12, 23),
        quantity: 4,
        unitPrice: 1700,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 180,
              child: PantryItemTile(item: item, today: today),
            ),
          ),
        ),
      );
      expect(find.text('Telur Ayam'), findsOneWidget);
      expect(find.text('4 butir'), findsOneWidget);
      expect(find.text('Rp 6.800'), findsOneWidget);
      expect(find.text('23 Des 2026'), findsOneWidget);
      expect(find.text('Sisa 3 hari'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsNothing);
      expect(find.byIcon(Icons.remove), findsNothing);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('today and past dates have distinct labels', (tester) async {
    final today = DateTime(2026, 12, 20);
    final item = mockPantryItems.first;
    Widget card(DateTime expiry) => MaterialApp(
      home: Scaffold(
        body: PantryItemTile(
          item: item.copyWith(expiryDate: expiry),
          today: today,
        ),
      ),
    );
    await tester.pumpWidget(card(today));
    expect(find.text('Hari ini'), findsOneWidget);
    await tester.pumpWidget(card(DateTime(2026, 12, 19)));
    expect(find.text('Kedaluwarsa'), findsOneWidget);
  });
}
