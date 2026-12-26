
import 'package:budget_bites/features/pantry/screens/pantry_screen.dart';
import 'package:budget_bites/features/pantry/widgets/discard_item_sheet.dart';
import 'package:budget_bites/features/pantry/widgets/pantry_item_tile.dart';
import 'package:budget_bites/navigation/data/mock_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void _configureViewport(
  WidgetTester tester, {
  Size size = const Size(800, 1200),
}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Finder _inventoryTiles() => find.byWidgetPredicate(
  (widget) => widget is PantryItemTile && !widget.compact,
);

Finder _verticalScrollable() => find.byWidgetPredicate(
  (widget) =>
      widget is Scrollable &&
      widget.axisDirection == AxisDirection.down,
).first;

Future<void> _selectCategory(
  WidgetTester tester,
  String label,
) async {
  final filter = find.byTooltip('Filter kategori');

  expect(filter, findsOneWidget);

  await tester.ensureVisible(filter);
  await tester.pumpAndSettle();

  await tester.tap(filter);
  await tester.pumpAndSettle();

  final menuItem = find.widgetWithText(
    CheckedPopupMenuItem<String>,
    label,
  );

  expect(menuItem, findsOneWidget);

  await tester.ensureVisible(menuItem);
  await tester.pumpAndSettle();

  expect(menuItem.hitTestable(), findsOneWidget);

  await tester.tap(menuItem.hitTestable());
  await tester.pumpAndSettle();
}

Future<void> _showInventory(
  WidgetTester tester,
) async {
  await tester.scrollUntilVisible(
    _inventoryTiles().first,
    150,
    scrollable: _verticalScrollable(),
  );

  await tester.pumpAndSettle();
}

void main() {
  group('PantryScreen', () {
    testWidgets(
      'Kelola bahan selects expired stock and discard opens '
      'the sheet again after cancel',
      (tester) async {
        _configureViewport(
          tester,
          size: const Size(390, 900),
        );

        final expired = mockPantryItems.first.copyWith(
          expiryDate: DateTime(2026, 12, 18),
        );

        final fresh = mockPantryItems[2].copyWith(
          expiryDate: DateTime(2027),
        );

        var discarded = false;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: PantryScreen(
                items: [expired, fresh],
                today: DateTime(2026, 12, 20),
                onDiscardItem: (
                  item, {
                  required buyAgain,
                }) async {
                  expect(item.id, expired.id);
                  expect(buyAgain, isFalse);

                  discarded = true;
                },
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        final manageButton = find.text('Kelola bahan');

        await tester.ensureVisible(manageButton);
        await tester.tap(manageButton);
        await tester.pumpAndSettle();

        final expiredFilter = find.widgetWithText(
          ChoiceChip,
          'Kadaluwarsa (1)',
        );

        expect(expiredFilter, findsOneWidget);

        final filter = tester.widget<ChoiceChip>(
          expiredFilter,
        );

        expect(filter.selected, isTrue);

        final discardButton = find.text('Buang bahan');

        await tester.scrollUntilVisible(
          discardButton,
          200,
          scrollable: _verticalScrollable(),
        );

        await tester.ensureVisible(discardButton);
        await tester.tap(discardButton);
        await tester.pumpAndSettle();

        expect(
          find.byType(DiscardItemSheet),
          findsOneWidget,
        );

        final cancelButton = find.descendant(
          of: find.byType(DiscardItemSheet),
          matching: find.text('Batal'),
        );

        await tester.ensureVisible(cancelButton);
        await tester.tap(cancelButton);
        await tester.pumpAndSettle();

        expect(discarded, isFalse);

        expect(
          find.byType(DiscardItemSheet),
          findsNothing,
        );

        // The discard action must be available after cancel.
        await tester.ensureVisible(discardButton);
        await tester.pumpAndSettle();

        await tester.tap(discardButton);
        await tester.pumpAndSettle();

        expect(
          find.byType(DiscardItemSheet),
          findsOneWidget,
        );

        final confirmButton = find.descendant(
          of: find.byType(DiscardItemSheet),
          matching: find.text('Buang dan catat'),
        );

        await tester.ensureVisible(confirmButton);
        await tester.tap(confirmButton);
        await tester.pumpAndSettle();

        expect(discarded, isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'shows empty inventory without a manual add action',
      (tester) async {
        _configureViewport(tester);

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: PantryScreen(),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.text('Pantry kosong'),
          findsOneWidget,
        );

        expect(
          find.byType(PantryItemTile),
          findsNothing,
        );

        expect(
          find.byIcon(Icons.add),
          findsNothing,
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'expiry shelf, search and category filters use actual stock',
      (tester) async {
        _configureViewport(tester);

        final today = DateTime(2026, 12, 20);

        final stock = [
          mockPantryItems[0].copyWith(
            expiryDate: DateTime(2026, 12, 21),
          ),
          mockPantryItems[2].copyWith(
            expiryDate: DateTime(2026, 12, 19),
          ),
          mockPantryItems[4].copyWith(
            expiryDate: DateTime(2027),
          ),
          mockPantryItems[1].copyWith(
            quantity: 0,
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: PantryScreen(
                items: stock,
                today: today,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.text(
            '1 mendekati kedaluwarsa • 1 kedaluwarsa',
          ),
          findsOneWidget,
        );

        expect(find.text('3 bahan'), findsOneWidget);
        expect(find.text('Tahu Kuning'), findsNothing);

        final grid = _inventoryTiles();

        // Apply category filter.
        await _selectCategory(tester, 'Bumbu (1)');
        await _showInventory(tester);

        expect(
          tester
              .widgetList<PantryItemTile>(grid)
              .map((card) => card.item.name),
          ['Bawang Putih'],
        );

        expect(
          find.text('1 dari 3 bahan'),
          findsOneWidget,
        );

        // Reset category filter.
        await _selectCategory(
          tester,
          'Semua kategori (3)',
        );

        final search = find.widgetWithText(
          TextField,
          'Cari bahan pantry',
        );

        await tester.ensureVisible(search);
        await tester.enterText(search, 'telur');
        await tester.pumpAndSettle();

        await _showInventory(tester);

        expect(
          tester
              .widgetList<PantryItemTile>(grid)
              .map((card) => card.item.name),
          ['Telur Ayam'],
        );

        expect(
          find.text('1 dari 3 bahan'),
          findsOneWidget,
        );

        // Clear search and restore all stocked ingredients.
        final clearSearch = find.byTooltip(
          'Hapus pencarian',
        );

        await tester.ensureVisible(clearSearch);
        await tester.tap(clearSearch);
        await tester.pumpAndSettle();

        expect(find.text('3 bahan'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'search controls appear below stored ingredients heading',
      (tester) async {
        _configureViewport(tester);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: PantryScreen(
                items: [
                  mockPantryItems.first.copyWith(
                    expiryDate: DateTime(2027),
                  ),
                ],
                today: DateTime(2026, 12, 20),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        final heading = find.text('Bahan tersimpan');

        final search = find.widgetWithText(
          TextField,
          'Cari bahan pantry',
        );

        expect(heading, findsOneWidget);
        expect(search, findsOneWidget);

        await tester.ensureVisible(search);
        await tester.pumpAndSettle();

        expect(
          tester.getTopLeft(search).dy,
          greaterThanOrEqualTo(
            tester.getBottomLeft(heading).dy,
          ),
        );

        expect(
          find.byTooltip('Urutkan bahan'),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'search without matching ingredients shows empty result',
      (tester) async {
        _configureViewport(tester);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: PantryScreen(
                items: [
                  mockPantryItems.first.copyWith(
                    expiryDate: DateTime(2027),
                  ),
                ],
                today: DateTime(2026, 12, 20),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        final search = find.widgetWithText(
          TextField,
          'Cari bahan pantry',
        );

        await tester.ensureVisible(search);

        await tester.enterText(
          search,
          'bahan-tidak-tersedia',
        );

        await tester.pumpAndSettle();

        final emptyResult = find.text(
          'Bahan tidak ditemukan',
        );

        await tester.scrollUntilVisible(
          emptyResult,
          150,
          scrollable: _verticalScrollable(),
        );

        expect(emptyResult, findsOneWidget);
        expect(_inventoryTiles(), findsNothing);

        final reset = find.text('Reset filter');

        await tester.ensureVisible(reset);
        await tester.tap(reset);
        await tester.pumpAndSettle();

        await _showInventory(tester);

        expect(
          tester
              .widgetList<PantryItemTile>(_inventoryTiles())
              .map((card) => card.item.name),
          ['Telur Ayam'],
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'sort by ingredient name orders visible inventory',
      (tester) async {
        _configureViewport(tester);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: PantryScreen(
                items: [
                  mockPantryItems[0].copyWith(
                    expiryDate: DateTime(2027),
                  ),
                  mockPantryItems[4].copyWith(
                    expiryDate: DateTime(2027, 1, 2),
                  ),
                ],
                today: DateTime(2026, 12, 20),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        final sortButton = find.byTooltip(
          'Urutkan bahan',
        );

        await tester.ensureVisible(sortButton);
        await tester.tap(sortButton);
        await tester.pumpAndSettle();

        final sortByName = find.widgetWithText(
          CheckedPopupMenuItem<bool>,
          'Nama bahan',
        );

        expect(sortByName, findsOneWidget);

        await tester.ensureVisible(sortByName);
        await tester.pumpAndSettle();
        await tester.tap(sortByName);
        await tester.pumpAndSettle();

        await _showInventory(tester);

        expect(
          tester
              .widgetList<PantryItemTile>(_inventoryTiles())
              .map((card) => card.item.name),
          ['Bawang Putih', 'Telur Ayam'],
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'SDG recipe and food-waste actions open real callbacks',
      (tester) async {
        _configureViewport(tester);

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

        await tester.pumpAndSettle();

        final recipeSection = find.text(
          'Masak dari stok',
        );

        await tester.ensureVisible(recipeSection);
        await tester.tap(recipeSection);
        await tester.pumpAndSettle();

        final recipe = find.text('Sup Sayur');

        await tester.ensureVisible(recipe);
        await tester.tap(recipe);
        await tester.pumpAndSettle();

        expect(recipeOpened, isTrue);

        final wasteButton = find.text(
          'Catat sisa makanan',
        );

        await tester.ensureVisible(wasteButton);
        await tester.tap(wasteButton);
        await tester.pumpAndSettle();

        expect(wasteOpened, isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'food-waste action is hidden when callback is unavailable',
      (tester) async {
        _configureViewport(tester);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: PantryScreen(
                items: [
                  mockPantryItems.first.copyWith(
                    expiryDate: DateTime(2027),
                  ),
                ],
                today: DateTime(2026, 12, 20),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.text('Catat sisa makanan'),
          findsNothing,
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'scan ingredient action invokes its callback',
      (tester) async {
        _configureViewport(tester);

        var scanned = false;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: PantryScreen(
                onScan: () => scanned = true,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        final scanButton = find.text('Pindai bahan');

        expect(scanButton, findsOneWidget);

        await tester.ensureVisible(scanButton);
        await tester.tap(scanButton);
        await tester.pumpAndSettle();

        expect(scanned, isTrue);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
