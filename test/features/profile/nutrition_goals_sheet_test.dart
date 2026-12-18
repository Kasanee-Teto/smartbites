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
  testWidgets('goal form validates off-screen values before saving', (
    tester,
  ) async {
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
                      builder: (_) => const NutritionGoalsSheet(goals: {}),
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
    final energy = find.widgetWithText(
      TextFormField,
      'Target ${Nutrient.calories.label}',
    );
    await tester.enterText(energy, '0');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Target Protein'),
      '50',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final scrollable = find
        .descendant(
          of: find.byType(NutritionGoalsSheet),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Simpan target'),
      300,
      scrollable: scrollable,
    );
    await _tap(tester, find.text('Simpan target'));
    expect(saved, isEmpty);
    expect(find.byType(NutritionGoalsSheet), findsOneWidget);
    await tester.scrollUntilVisible(energy, -300, scrollable: scrollable);
    await tester.enterText(energy, '1800');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Simpan target'),
      300,
      scrollable: scrollable,
    );
    await _tap(tester, find.text('Simpan target'));
    expect(saved[Nutrient.calories], 1800);
    expect(saved[Nutrient.protein], 50);
  });
}
