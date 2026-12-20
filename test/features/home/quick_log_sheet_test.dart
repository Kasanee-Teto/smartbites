import 'package:budget_bites/core/theme/app_theme.dart';
import 'package:budget_bites/features/home/widgets/quick_log_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const pantry = [
    (name: 'Telur', basePrice: 8000),
    (name: 'Tahu', basePrice: 0),
    (name: 'Bayam', basePrice: 4000),
    (name: 'Wortel', basePrice: 6000),
    (name: 'Tempe', basePrice: 5000),
  ];

  testWidgets('waste pane expands only one item and searches the full pantry', (
    tester,
  ) async {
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
            pantryEntries: pantry,
            onLogExternalMeal: (_, _, {replacedPlannedMealId}) {},
            onLogWaste: (name, portion, loss) => logged = (name, portion, loss),
            onNoWaste: () {},
            onOpenWasteForm: () => opened = true,
          ),
        ),
      ),
    );
    expect(find.text('Sedikit'), findsNothing);
    expect(find.text('Wortel'), findsNothing);
    await tester.tap(find.text('Telur'));
    await tester.pumpAndSettle();
    expect(find.text('Sedikit'), findsOneWidget);
    await tester.tap(find.text('Tahu'));
    await tester.pumpAndSettle();
    expect(find.text('Sedikit'), findsOneWidget);
    await tester.tap(find.text('Semua'));
    expect(logged, ('Tahu', 'Semua', 0));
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
    await tester.tap(find.text('Setengah'));
    expect(logged, ('Wortel', 'Setengah', 3000));
    await tester.enterText(search, 'tidak ditemukan');
    await tester.pumpAndSettle();
    expect(find.text('Bahan tidak ditemukan.'), findsOneWidget);
    final less = find.text('Tampilkan lebih sedikit');
    await tester.ensureVisible(less);
    await tester.tap(less);
    await tester.pumpAndSettle();
    expect(find.text('Telur'), findsOneWidget);
    expect(find.text('Sedikit'), findsNothing);
    final details = find.text('Buka Halaman Sisa Makanan');
    await tester.ensureVisible(details);
    await tester.tap(details);
    expect(opened, isTrue);
  });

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
}
