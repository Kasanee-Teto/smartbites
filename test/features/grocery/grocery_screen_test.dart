
import 'package:budget_bites/features/grocery/models/grocery_item.dart';
import 'package:budget_bites/features/grocery/screens/grocery_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void _configureViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1200);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Finder _dialogField(String label) => find.descendant(
  of: find.byType(AlertDialog),
  matching: find.widgetWithText(TextFormField, label),
);

Finder _unitField() => find.descendant(
  of: find.byType(AlertDialog),
  matching: find.byType(DropdownButtonFormField<String>),
);

Future<void> _openAddDialog(WidgetTester tester) async {
  final button = find.widgetWithText(OutlinedButton, 'Tambah');

  expect(button, findsOneWidget);

  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();

  expect(find.byType(AlertDialog), findsOneWidget);
}

Future<void> _enterField(
  WidgetTester tester,
  String label,
  String value,
) async {
  final field = _dialogField(label);

  expect(field, findsOneWidget);

  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pumpAndSettle();
}

Future<void> _submitDialog(WidgetTester tester) async {
  final button = find.descendant(
    of: find.byType(AlertDialog),
    matching: find.widgetWithText(FilledButton, 'Tambah'),
  );

  expect(button, findsOneWidget);

  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _selectUnit(
  WidgetTester tester,
  String unit,
) async {
  final dropdown = _unitField();

  expect(dropdown, findsOneWidget);

  await tester.ensureVisible(dropdown);
  await tester.tap(dropdown);
  await tester.pumpAndSettle();

  final option = find.text(unit).last;

  await tester.ensureVisible(option);
  await tester.pumpAndSettle();
  await tester.tap(option);
  await tester.pumpAndSettle();
}

String? _quantityText(WidgetTester tester) =>
    tester.widget<TextFormField>(
      _dialogField('Jumlah'),
    ).controller?.text;

void main() {
  group('GroceryScreen', () {
    testWidgets(
      'supermarket searches, changes packs, checks out and keeps catalog',
      (tester) async {
        _configureViewport(tester);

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

        final items = [...catalog];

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
                    final index = items.indexWhere(
                      (item) => item.id == id,
                    );

                    items[index] = items[index].copyWith(
                      isChecked: !items[index].isChecked,
                    );
                  }),
                  onAddItem: (item) => setState(
                    () => items.add(item),
                  ),
                  onUpdateItem: (item) => setState(() {
                    final index = items.indexWhere(
                      (entry) => entry.id == item.id,
                    );

                    items[index] = item;
                  }),
                  onClearChecked: () => setState(() {
                    purchased = items
                        .where((item) => item.isChecked)
                        .toList();

                    spent += purchased.fold<int>(
                      0,
                      (sum, item) => sum + item.price,
                    );

                    items.removeWhere(
                      (item) => item.isChecked,
                    );
                  }),
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        final search = find.widgetWithText(
          TextField,
          'Cari bahan belanja',
        );

        await tester.ensureVisible(search);
        await tester.enterText(search, 'tempe');
        await tester.pumpAndSettle();

        expect(find.text('Bayam Hijau'), findsNothing);

        final selectTempe = find.byTooltip(
          'Pilih Tempe Papan',
        );

        await tester.ensureVisible(selectTempe);
        await tester.tap(selectTempe);
        await tester.pumpAndSettle();

        final addTempe = find.byTooltip(
          'Tambah Tempe Papan',
        );

        await tester.ensureVisible(addTempe);
        await tester.tap(addTempe);
        await tester.pumpAndSettle();

        expect(items.first.quantity, 4);
        expect(items.first.price, 20000);

        // A third pack would exceed the weekly budget.
        await tester.tap(addTempe);
        await tester.pumpAndSettle();

        expect(items.first.packCount, 2);
        expect(items.first.quantity, 4);
        expect(items.first.price, 20000);

        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();

        final checkout = find.text(
          'Konfirmasi belanja (1)',
        );

        await tester.ensureVisible(checkout);
        await tester.tap(checkout);
        await tester.pumpAndSettle();

        expect(purchased.single.quantity, 4);
        expect(spent, 20000);

        expect(find.text('Tempe Papan'), findsOneWidget);
        expect(find.text('Rp 5.000'), findsOneWidget);

        await tester.ensureVisible(search);
        await tester.enterText(search, 'bayam');
        await tester.pumpAndSettle();

        final selectBayam = find.byTooltip(
          'Pilih Bayam Hijau',
        );

        await tester.ensureVisible(selectBayam);
        await tester.tap(selectBayam);
        await tester.pumpAndSettle();

        expect(items.single.isChecked, isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'add button is hidden when onAddItem is unavailable',
      (tester) async {
        _configureViewport(tester);

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: GroceryScreen(),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.widgetWithText(OutlinedButton, 'Tambah'),
          findsNothing,
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'custom product requires a name, quantity, unit and price',
      (tester) async {
        _configureViewport(tester);

        GroceryItem? added;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: GroceryScreen(
                onAddItem: (item) => added = item,
              ),
            ),
          ),
        );

        await _openAddDialog(tester);
        await _submitDialog(tester);

        expect(added, isNull);
        expect(find.byType(AlertDialog), findsOneWidget);

        expect(
          find.text('Masukkan nama bahan'),
          findsOneWidget,
        );

        expect(
          find.text('Masukkan harga yang valid'),
          findsOneWidget,
        );

        await _enterField(
          tester,
          'Nama bahan',
          '  Telur   Ayam  ',
        );

        await _enterField(tester, 'Jumlah', '1');
        await _enterField(
          tester,
          'Total harga (Rp)',
          '12000',
        );

        await _submitDialog(tester);

        expect(added, isNotNull);
        expect(added?.name, 'Telur Ayam');
        expect(added?.quantity, 1);
        expect(added?.unit, 'butir');
        expect(added?.price, 12000);

        expect(find.byType(AlertDialog), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'whole eggs automatically use locked butir measurement',
      (tester) async {
        _configureViewport(tester);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: GroceryScreen(
                onAddItem: (_) {},
              ),
            ),
          ),
        );

        await _openAddDialog(tester);

        await _enterField(
          tester,
          'Nama bahan',
          'Telur Ayam',
        );

        final unit = _unitField();

        expect(unit, findsOneWidget);

        final dropdown =
            tester.widget<DropdownButtonFormField<String>>(
          unit,
        );

        expect(dropdown.initialValue, 'butir');
        expect(dropdown.onChanged, isNull);

        expect(
          find.byIcon(Icons.lock_outline),
          findsOneWidget,
        );

        final editable = find.descendant(
          of: _dialogField('Jumlah'),
          matching: find.byType(EditableText),
        );

        expect(
          tester.widget<EditableText>(editable).keyboardType,
          const TextInputType.numberWithOptions(
            decimal: true,
          ),
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'egg quantity accepts half-unit measurement',
      (tester) async {
        _configureViewport(tester);

        GroceryItem? added;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: GroceryScreen(
                onAddItem: (item) => added = item,
              ),
            ),
          ),
        );

        await _openAddDialog(tester);

        await _enterField(
          tester,
          'Nama bahan',
          'Telur Ayam',
        );

        await _enterField(tester, 'Jumlah', '1,5');

        await _enterField(
          tester,
          'Total harga (Rp)',
          '4500',
        );

        await _submitDialog(tester);

        expect(added, isNotNull);
        expect(added?.name, 'Telur Ayam');
        expect(added?.quantity, 1.5);
        expect(added?.unit, 'butir');
        expect(added?.price, 4500);

        expect(find.byType(AlertDialog), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'egg quantity formatter rejects unsupported fractions',
      (tester) async {
        _configureViewport(tester);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: GroceryScreen(
                onAddItem: (_) {},
              ),
            ),
          ),
        );

        await _openAddDialog(tester);

        await _enterField(
          tester,
          'Nama bahan',
          'Telur Ayam',
        );

        await _enterField(tester, 'Jumlah', '0,5');
        expect(_quantityText(tester), '0,5');

        await _enterField(tester, 'Jumlah', '1,5');
        expect(_quantityText(tester), '1,5');

        // Invalid input must preserve the previous value.
        await _enterField(tester, 'Jumlah', '1,25');
        expect(_quantityText(tester), '1,5');

        await _enterField(tester, 'Jumlah', '2,75');
        expect(_quantityText(tester), '1,5');

        await _enterField(tester, 'Jumlah', '2');
        expect(_quantityText(tester), '2');

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'strict measurement rejects decimal quantities',
      (tester) async {
        _configureViewport(tester);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: GroceryScreen(
                onAddItem: (_) {},
              ),
            ),
          ),
        );

        await _openAddDialog(tester);

        await _enterField(
          tester,
          'Nama bahan',
          'Susu Kotak',
        );

        await _selectUnit(tester, 'kotak');

        await _enterField(tester, 'Jumlah', '2');
        expect(_quantityText(tester), '2');

        await _enterField(tester, 'Jumlah', '2,5');
        expect(_quantityText(tester), '2');

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'metric measurement accepts up to three decimal places',
      (tester) async {
        _configureViewport(tester);

        GroceryItem? added;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: GroceryScreen(
                onAddItem: (item) => added = item,
              ),
            ),
          ),
        );

        await _openAddDialog(tester);

        await _enterField(
          tester,
          'Nama bahan',
          'Beras',
        );

        await _selectUnit(tester, 'kg');

        await _enterField(tester, 'Jumlah', '0,125');
        expect(_quantityText(tester), '0,125');

        await _enterField(tester, 'Jumlah', '0,1255');
        expect(_quantityText(tester), '0,125');

        await _enterField(
          tester,
          'Total harga (Rp)',
          '5000',
        );

        await _submitDialog(tester);

        expect(added, isNotNull);
        expect(added?.name, 'Beras');
        expect(added?.quantity, 0.125);
        expect(added?.unit, 'kg');
        expect(added?.price, 5000);

        expect(find.byType(AlertDialog), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'zero quantity prevents custom ingredient submission',
      (tester) async {
        _configureViewport(tester);

        GroceryItem? added;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: GroceryScreen(
                onAddItem: (item) => added = item,
              ),
            ),
          ),
        );

        await _openAddDialog(tester);

        await _enterField(
          tester,
          'Nama bahan',
          'Telur Ayam',
        );

        await _enterField(tester, 'Jumlah', '0');

        await _enterField(
          tester,
          'Total harga (Rp)',
          '12000',
        );

        await _submitDialog(tester);

        expect(added, isNull);
        expect(find.byType(AlertDialog), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'cancel custom ingredient does not invoke add callback',
      (tester) async {
        _configureViewport(tester);

        GroceryItem? added;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: GroceryScreen(
                onAddItem: (item) => added = item,
              ),
            ),
          ),
        );

        await _openAddDialog(tester);

        await _enterField(
          tester,
          'Nama bahan',
          'Telur Ayam',
        );

        final cancel = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(
            TextButton,
            'Batal',
          ),
        );

        await tester.ensureVisible(cancel);
        await tester.tap(cancel);
        await tester.pumpAndSettle();

        expect(added, isNull);
        expect(find.byType(AlertDialog), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
