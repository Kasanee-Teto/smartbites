import 'package:budget_bites/features/grocery/models/grocery_item.dart';
import 'package:budget_bites/features/grocery/screens/grocery_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GroceryScreen Widget & Input Validation tests (FR-14..FR-17)', () {
    testWidgets(
      'validates empty/whitespace input, adds trimmed item, and toggles/clears',
      (tester) async {
        GroceryItem? addedItem;
        String? toggledId;
        var clearCheckedCalled = false;

        const items = [
          GroceryItem(
            id: 'g1',
            name: 'Tempe Papan',
            quantity: 2,
            unit: 'papan',
            price: 10000,
            isChecked: true,
          ),
          GroceryItem(
            id: 'g2',
            name: 'Bayam Hijau',
            quantity: 1,
            unit: 'ikat',
            price: 4000,
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: GroceryScreen(
                items: items,
                onAddItem: (item) => addedItem = item,
                onToggleItem: (id) => toggledId = id,
                onClearChecked: () => clearCheckedCalled = true,
              ),
            ),
          ),
        );

        // Total price and checked count
        expect(find.text('Rp 14.000'), findsOneWidget);
        expect(find.text('1 dari 2 selesai'), findsOneWidget);

        // Whitespace-only input is rejected
        await tester.enterText(find.byType(TextField), '   ');
        await tester.tap(find.byTooltip('Tambah item'));
        await tester.pump();
        expect(addedItem, isNull);

        // Valid input with extra whitespace is trimmed and normalized
        await tester.enterText(find.byType(TextField), '  Telur   Ayam  ');
        await tester.tap(find.byTooltip('Tambah item'));
        await tester.pump();
        expect(addedItem, isNotNull);
        expect(addedItem!.name, 'Telur Ayam');

        // Move checked items to Pantry CTA button
        await tester.tap(find.text('Pindahkan 1 item ke Pantry'));
        await tester.pump();
        expect(clearCheckedCalled, isTrue);

        // Toggle item
        await tester.tap(find.text('Bayam Hijau'));
        await tester.pump();
        expect(toggledId, 'g2');

        // SHOP-01 & SHOP-04: no repeated store label or 'Tersedia' copy
        expect(find.text('Pasar Tradisional'), findsNothing);
        expect(find.text('Tersedia'), findsNothing);

        // SHOP-05: quick filter for checked items
        await tester.tap(find.text('Dipilih (1)'));
        await tester.pump();
        expect(find.text('Tempe Papan'), findsOneWidget);
        expect(find.text('Bayam Hijau'), findsNothing);
      },
    );
  });
}
