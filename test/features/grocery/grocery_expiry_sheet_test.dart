import 'package:budget_bites/core/theme/app_theme.dart';
import 'package:budget_bites/core/utils/formatters.dart';
import 'package:budget_bites/features/grocery/models/grocery_item.dart';
import 'package:budget_bites/features/grocery/widgets/grocery_expiry_sheet.dart';
import 'package:budget_bites/navigation/data/scan_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2026, 12, 26);
  const items = [
    GroceryItem(
      id: 'g_chicken',
      name: 'Dada Ayam',
      quantity: 500,
      unit: 'g',
      price: 25000,
      isChecked: true,
    ),
    GroceryItem(
      id: 'g_spinach',
      name: 'Bayam Segar',
      quantity: 1,
      unit: 'ikat',
      price: 4000,
      isChecked: true,
    ),
    GroceryItem(
      id: 'g_rice',
      name: 'Beras Pulen',
      quantity: 1,
      unit: 'kg',
      price: 15000,
      isChecked: true,
    ),
  ];

  DateTime initialExpiry(GroceryItem item) {
    final days = suggestedExpiryDaysForIngredient(item.name);
    return DateTime(today.year, today.month, today.day + days);
  }

  test('suggestedExpiryDaysForIngredient maps ingredient groups properly', () {
    expect(suggestedExpiryDaysForIngredient('Dada Ayam'), 1);
    expect(suggestedExpiryDaysForIngredient('Bayam Segar'), 2);
    expect(suggestedExpiryDaysForIngredient('Tahu Kuning'), 2);
    expect(suggestedExpiryDaysForIngredient('Kaldu Ayam'), 1);
    expect(suggestedExpiryDaysForIngredient('Nasi Putih'), 3);
    expect(suggestedExpiryDaysForIngredient('Beras Pulen'), 7);
    expect(suggestedExpiryDaysForIngredient('Telur Ayam'), 7);
  });

  testWidgets('expiry sheet pre-fills defaults and returns edited date map', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Map<String, DateTime>? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await showGroceryExpirySheet(
                  context,
                  items: items,
                  today: today,
                  initialExpiryFor: initialExpiry,
                );
              },
              child: const Text('Buka'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    expect(
      find.text('${shortIndonesianDate(DateTime(2026, 12, 27))} (+1 hari)'),
      findsOneWidget,
    );
    expect(
      find.text('${shortIndonesianDate(DateTime(2026, 12, 28))} (+2 hari)'),
      findsOneWidget,
    );
    expect(
      find.text('${shortIndonesianDate(DateTime(2027, 1, 2))} (+7 hari)'),
      findsOneWidget,
    );

    // Edit Dada Ayam expiry date via date picker
    await tester.tap(find.byTooltip('Ubah tanggal kadaluarsa Dada Ayam'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('30'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(
      find.text('${shortIndonesianDate(DateTime(2026, 12, 30))} (+4 hari)'),
      findsOneWidget,
    );

    await tester.tap(find.text('Simpan ke Pantry (3)'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!['g_chicken'], DateTime(2026, 12, 30));
    expect(result!['g_spinach'], DateTime(2026, 12, 28));
    expect(result!['g_rice'], DateTime(2027, 1, 2));
  });

  testWidgets('cancel returns null without saving', (tester) async {
    var called = false;
    Map<String, DateTime>? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await showGroceryExpirySheet(
                  context,
                  items: [items.first],
                  today: today,
                  initialExpiryFor: initialExpiry,
                );
                called = true;
              },
              child: const Text('Buka'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(called, isTrue);
    expect(result, isNull);
  });

  testWidgets('compact expiry sheet supports 2x text scale with no overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: GroceryExpirySheet(
            items: items,
            today: today,
            initialExpiryFor: initialExpiry,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Atur tanggal kadaluarsa'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
