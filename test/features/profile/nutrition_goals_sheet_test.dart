import 'package:budget_bites/core/theme/app_theme.dart';
import 'package:budget_bites/features/meals/logic/meal_planning.dart';
import 'package:budget_bites/features/profile/widgets/nutrition_goals_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _tap(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      180,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 30,
    );
  }
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

Widget _app(Widget home, {double scale = 1}) => MaterialApp(
  theme: AppTheme.lightTheme,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: child!,
  ),
  home: home,
);

void main() {
  testWidgets(
    'goal steppers preserve off-screen values and clear zero targets',
    (tester) async {
      var saved = <Nutrient, double>{};
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  final result =
                      await showModalBottomSheet<Map<Nutrient, double>>(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => const NutritionGoalsSheet(
                          goals: {Nutrient.calories: 50},
                        ),
                      );
                  if (result != null) saved = result;
                },
                child: const Text('Open goals'),
              ),
            ),
          ),
        ),
      );
      await _tap(tester, find.text('Open goals'));
      final decrease = find.byTooltip(
        'Kurangi Kalori. Tahan untuk mengubah 10 langkah.',
      );
      await _tap(tester, decrease);
      await _tap(tester, decrease);
      final protein = find.byTooltip(
        'Tambah Protein. Tahan untuk mengubah 10 langkah.',
      );
      await tester.ensureVisible(protein);
      await tester.longPress(protein);
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Vitamin & mineral'));
      final calcium = find.byTooltip(
        'Tambah Kalsium. Tahan untuk mengubah 10 langkah.',
      );
      await _tap(tester, calcium);
      await _tap(tester, find.text('Simpan target'));
      expect(find.byType(NutritionGoalsSheet), findsNothing);
      expect(saved, {Nutrient.protein: 50, Nutrient.calcium: 50});
    },
  );
}
