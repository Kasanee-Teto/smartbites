import 'package:budget_bites/features/pantry/screens/pantry_screen.dart';
import 'package:budget_bites/features/pantry/widgets/discard_item_sheet.dart';
import 'package:budget_bites/features/pantry/widgets/pantry_item_tile.dart';
import 'package:budget_bites/navigation/data/mock_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Kelola bahan selects expired stock and discard opens the sheet again after cancel',
    (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final expired = mockPantryItems.first.copyWith(
        expiryDate: DateTime(2026, 12, 18),
      );
      final fresh = mockPantryItems[2].copyWith(expiryDate: DateTime(2027));
      var discarded = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PantryScreen(
              items: [expired, fresh],
              today: DateTime(2026, 12, 20),
              onDiscardItem: (item, {required buyAgain}) async {
                expect(item.id, expired.id);
                expect(buyAgain, isFalse);
                discarded = true;
              },
            ),
          ),
        ),
      );
      await tester.ensureVisible(find.text('Kelola bahan'));
      await tester.tap(find.text('Kelola bahan'));
      await tester.pumpAndSettle();
      final filter = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, 'Kadaluwarsa (1)'),
      );
      expect(filter.selected, isTrue);
      await tester.scrollUntilVisible(
        find.text('Buang bahan'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Buang bahan'));
      await tester.pumpAndSettle();
      expect(find.byType(DiscardItemSheet), findsOneWidget);
      await tester.ensureVisible(find.text('Batal'));
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(discarded, isFalse);
      await tester.tap(find.text('Buang bahan'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Buang dan catat'));
      await tester.tap(find.text('Buang dan catat'));
      await tester.pumpAndSettle();
      expect(discarded, isTrue);
    },
  );
  testWidgets('shows empty inventory without a manual add action', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: PantryScreen())),
    );
    expect(find.text('Pantry kosong'), findsOneWidget);
    expect(find.byType(PantryItemTile), findsNothing);
    expect(find.byIcon(Icons.add), findsNothing);
  });

  testWidgets('expiry shelf, search and category filters use actual stock', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final today = DateTime(2026, 12, 20);
    final stock = [
      mockPantryItems[0].copyWith(expiryDate: DateTime(2026, 12, 21)),
      mockPantryItems[2].copyWith(expiryDate: DateTime(2026, 12, 19)),
      mockPantryItems[4].copyWith(expiryDate: DateTime(2027)),
      mockPantryItems[1].copyWith(quantity: 0),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PantryScreen(items: stock, today: today),
        ),
      ),
    );
    expect(
      find.text('1 mendekati kedaluwarsa • 1 kedaluwarsa'),
      findsOneWidget,
    );
    expect(find.text('3 bahan'), findsOneWidget);
    expect(find.text('Tahu Kuning'), findsNothing);
    await tester.ensureVisible(find.byTooltip('Filter kategori'));
    await tester.tap(find.byTooltip('Filter kategori'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bumbu (1)'));
    await tester.pumpAndSettle();
    final grid = find.byWidgetPredicate(
      (widget) => widget is PantryItemTile && !widget.compact,
    );
    expect(
      tester.widgetList<PantryItemTile>(grid).map((card) => card.item.name),
      ['Bawang Putih'],
    );
    await tester.ensureVisible(find.byTooltip('Filter kategori'));
    await tester.tap(find.byTooltip('Filter kategori'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Semua kategori (3)'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.widgetWithText(TextField, 'Cari bahan pantry'),
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Cari bahan pantry'),
      'telur',
    );
    await tester.pumpAndSettle();
    expect(
      tester.widgetList<PantryItemTile>(grid).map((card) => card.item.name),
      ['Telur Ayam'],
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('SDG recipe and food-waste actions open real callbacks', (
    tester,
  ) async {
    var recipeOpened = false;
    var wasteOpened = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PantryScreen(
            items: [
              mockPantryItems.first.copyWith(
                expiryDate: DateTime(2026, 12, 22),
              ),
            ],
            today: DateTime(2026, 12, 20),
            suggestions: [
              (
                name: 'Sup Sayur',
                imageAsset: '',
                coverage: .75,
                onOpen: () => recipeOpened = true,
              ),
            ],
            onOpenWaste: () => wasteOpened = true,
          ),
        ),
      ),
    );
    await tester.ensureVisible(find.text('Masak dari stok'));
    await tester.tap(find.text('Masak dari stok'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Sup Sayur'));
    await tester.tap(find.text('Sup Sayur'));
    expect(recipeOpened, isTrue);
    await tester.ensureVisible(find.text('Catat sisa makanan'));
    await tester.tap(find.text('Catat sisa makanan'));
    expect(wasteOpened, isTrue);
  });
}
