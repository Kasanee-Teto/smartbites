import 'package:budget_bites/core/theme/app_theme.dart';
import 'package:budget_bites/features/home/widgets/quick_log_sheet.dart';
import 'package:budget_bites/features/pantry/models/pantry_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const pantryEntries = [
    (name: 'Telur', basePrice: 8000),
    (name: 'Tahu', basePrice: 0),
    (name: 'Bayam', basePrice: 4000),
    (name: 'Wortel', basePrice: 6000),
    (name: 'Tempe', basePrice: 5000),
  ];

  final pantryItems = [
    PantryItem(
      id: 'p1',
      name: 'Telur',
      category: 'Protein',
      quantity: 4,
      minQuantity: 2,
      unit: 'butir',
      expiryDate: DateTime(2026, 12, 30),
      unitPrice: 2000,
    ),
    PantryItem(
      id: 'p2',
      name: 'Tahu',
      category: 'Protein',
      quantity: 2,
      minQuantity: 1,
      unit: 'potong',
      expiryDate: DateTime(2026, 12, 28),
    ),
    PantryItem(
      id: 'p3',
      name: 'Bayam',
      category: 'Sayuran',
      quantity: 1,
      minQuantity: 1,
      unit: 'ikat',
      expiryDate: DateTime(2026, 12, 28),
      unitPrice: 4000,
    ),
    PantryItem(
      id: 'p4',
      name: 'Wortel',
      category: 'Sayuran',
      quantity: 3,
      minQuantity: 1,
      unit: 'buah',
      expiryDate: DateTime(2026, 12, 31),
      unitPrice: 2000,
    ),
    PantryItem(
      id: 'p5',
      name: 'Tempe',
      category: 'Protein',
      quantity: 2,
      minQuantity: 1,
      unit: 'potong',
      expiryDate: DateTime(2026, 12, 29),
      unitPrice: 2500,
    ),
  ];

  testWidgets(
    'waste pane uses inline unit-accurate controls, searches full pantry, and collapses non-pantry form',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      (String, String, int)? logged;
      var opened = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: QuickLogSheet(
              initialTab: 1,
              pantryItems: pantryItems,
              pantryEntries: pantryEntries,
              onLogExternalMeal: (_, _, {replacedPlannedMealId}) {},
              onLogWaste: (name, portion, loss) =>
                  logged = (name, portion, loss),
              onNoWaste: () {},
              onOpenWasteForm: () => opened = true,
            ),
          ),
        ),
      );

      // No fraction chips and manual form is collapsed initially
      expect(find.text('Sedikit'), findsNothing);
      expect(find.text('Setengah'), findsNothing);
      expect(find.text('Atur jumlah'), findsNothing);
      expect(find.text('Wortel'), findsNothing);
      expect(find.text('Nama makanan / bahan'), findsNothing);

      // Expand Telur: stepper + proportional loss
      await tester.tap(find.text('Telur'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Kurangi jumlah'), findsOneWidget);
      expect(find.byTooltip('Tambah jumlah'), findsOneWidget);
      expect(find.text('Buang semua'), findsOneWidget);
      expect(find.text('Catat'), findsOneWidget);
      expect(find.text('Rp 2.000'), findsOneWidget);

      // Stepper increments by 0.5 for butir -> 1.5 butir = Rp 3.000
      await tester.tap(find.byTooltip('Tambah jumlah'));
      await tester.pumpAndSettle();
      expect(find.text('Rp 3.000'), findsOneWidget);
      await tester.tap(find.text('Catat'));
      expect(logged, ('Telur', '1.5 butir', 3000));

      // Expanding another item collapses the previous one
      await tester.tap(find.text('Tahu'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Tambah jumlah'), findsOneWidget);
      expect(find.text('Harga belum tersedia'), findsOneWidget);
      await tester.tap(find.text('Buang semua'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Catat'));
      expect(logged, ('Tahu', '2 potong', 0));

      // Search full pantry and log Wortel inline
      final showAll = find.text('Lihat semua 5 bahan');
      await tester.ensureVisible(showAll);
      await tester.tap(showAll);
      await tester.pumpAndSettle();
      final search = find.widgetWithText(TextField, 'Cari bahan pantry');
      await tester.enterText(search, 'WORTEL');
      await tester.pumpAndSettle();
      expect(find.text('Telur'), findsNothing);
      await tester.tap(find.text('Wortel'));
      await tester.pumpAndSettle();
      final qtyField = find.descendant(
        of: find.byType(Material),
        matching: find.byWidgetPredicate(
          (w) => w is TextField && w.decoration?.suffixText == 'buah',
        ),
      );
      await tester.enterText(qtyField, '1,5');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Catat'));
      expect(logged, ('Wortel', '1.5 buah', 3000));

      // Exceeding max stock disables Catat and shows validation error
      await tester.enterText(qtyField, '5');
      await tester.pumpAndSettle();
      expect(find.text('Maksimal 3 buah'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Catat'))
            .onPressed,
        isNull,
      );

      await tester.enterText(search, 'tidak ditemukan');
      await tester.pumpAndSettle();
      expect(find.text('Bahan tidak ditemukan.'), findsOneWidget);
      final less = find.text('Tampilkan lebih sedikit');
      await tester.ensureVisible(less);
      await tester.tap(less);
      await tester.pumpAndSettle();
      expect(find.text('Telur'), findsOneWidget);
      expect(find.byTooltip('Tambah jumlah'), findsNothing);

      // Toggle collapsible non-pantry form
      final manualToggle = find.text('Catat makanan di luar pantry');
      await tester.ensureVisible(manualToggle);
      await tester.tap(manualToggle);
      await tester.pumpAndSettle();
      expect(find.text('Nama makanan / bahan'), findsOneWidget);
      final nameField = find.widgetWithText(TextField, 'Nama makanan / bahan');
      await tester.ensureVisible(nameField);
      await tester.enterText(nameField, 'Nasi Uduk');
      final manualQty = find.widgetWithText(TextField, 'Jumlah');
      await tester.ensureVisible(manualQty);
      await tester.enterText(manualQty, '1');
      final submitManual = find.text('Catat Sisa Makanan');
      await tester.ensureVisible(submitManual);
      await tester.tap(submitManual);
      expect(logged, ('Nasi Uduk', '1 porsi', 0));

      final details = find.text('Buka Halaman Sisa Makanan');
      await tester.ensureVisible(details);
      await tester.tap(details);
      expect(opened, isTrue);
    },
  );

  testWidgets('compact waste pane supports large text and empty stock', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var count = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: QuickLogSheet(
            initialTab: 1,
            onLogExternalMeal: (_, _, {replacedPlannedMealId}) {},
            onLogWaste: (_, _, _) {},
            onNoWaste: () => count++,
          ),
        ),
      ),
    );
    expect(find.text('Belum ada bahan di pantry.'), findsOneWidget);
    final noWaste = find.byTooltip('Catat tanpa sisa');
    await tester.ensureVisible(noWaste);
    await tester.tap(noWaste);
    expect(count, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'compact waste pane expanded card has no overflow at 2x text scale',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: Scaffold(
            body: QuickLogSheet(
              initialTab: 1,
              pantryItems: pantryItems,
              pantryEntries: pantryEntries,
              onLogExternalMeal: (_, _, {replacedPlannedMealId}) {},
              onLogWaste: (_, _, _) {},
              onNoWaste: () {},
            ),
          ),
        ),
      );
      final telur = find.text('Telur');
      await tester.ensureVisible(telur);
      await tester.tap(telur);
      await tester.pumpAndSettle();
      expect(find.text('Catat'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
