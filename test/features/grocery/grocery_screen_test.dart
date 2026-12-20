import 'package:budget_bites/features/grocery/models/grocery_item.dart';
import 'package:budget_bites/features/grocery/screens/grocery_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'supermarket searches, changes packs, checks out and keeps catalog',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const catalog = [
        GroceryItem(
          id: 'g1',
          name: 'Tempe Papan',
          quantity: 2,
          unit: 'papan',
          price: 10000,
        ),
        GroceryItem(
          id: 'g2',
          name: 'Bayam Hijau',
          quantity: 1,
          unit: 'ikat',
          price: 4000,
        ),
      ];
      final items = <GroceryItem>[...catalog];
      var spent = 0;
      var purchased = <GroceryItem>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => GroceryScreen(
                items: items,
                catalog: catalog,
                weeklyBudget: 25000,
                spentThisWeek: spent,
                onToggleItem: (id) => setState(() {
                  final i = items.indexWhere((item) => item.id == id);
                  items[i] = items[i].copyWith(isChecked: !items[i].isChecked);
                }),
                onAddItem: (item) => setState(() => items.add(item)),
                onUpdateItem: (item) => setState(
                  () =>
                      items[items.indexWhere((entry) => entry.id == item.id)] =
                          item,
                ),
                onClearChecked: () => setState(() {
                  purchased = items.where((item) => item.isChecked).toList();
                  spent += purchased.fold(0, (sum, item) => sum + item.price);
                  items.removeWhere((item) => item.isChecked);
                }),
              ),
            ),
          ),
        ),
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Cari bahan belanja'),
        'tempe',
      );
      await tester.pumpAndSettle();
      expect(find.text('Bayam Hijau'), findsNothing);
      await tester.tap(find.byTooltip('Pilih Tempe Papan'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Tambah Tempe Papan'));
      await tester.pumpAndSettle();
      expect(items.first.quantity, 4);
      expect(items.first.price, 20000);
      await tester.tap(find.byTooltip('Tambah Tempe Papan'));
      await tester.pumpAndSettle();
      expect(items.first.packCount, 2);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Konfirmasi belanja (1)'));
      await tester.pumpAndSettle();
      expect(purchased.single.quantity, 4);
      expect(spent, 20000);
      expect(find.text('Tempe Papan'), findsOneWidget);
      expect(find.text('Rp 5.000'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Cari bahan belanja'),
        'bayam',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Pilih Bayam Hijau'));
      await tester.pumpAndSettle();
      expect(items.single.isChecked, isTrue);
    },
  );

  testWidgets('custom product requires a name, quantity, unit and price', (
    tester,
  ) async {
    GroceryItem? added;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: GroceryScreen(onAddItem: (item) => added = item)),
      ),
    );
    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();
    final dialog = find.byType(AlertDialog);
    final button = find.descendant(of: dialog, matching: find.text('Tambah'));
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(added, isNull);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama bahan'),
      '  Telur   Ayam  ',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Total harga (Rp)'),
      '12000',
    );
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(added?.name, 'Telur Ayam');
    expect(added?.price, 12000);
  });
}
