import 'package:budget_bites/core/theme/app_theme.dart';
import 'package:budget_bites/features/meals/logic/meal_planning.dart';
import 'package:budget_bites/features/meals/screens/meal_plan_screen.dart';
import 'package:budget_bites/features/profile/widgets/nutrition_goals_sheet.dart';
import 'package:budget_bites/navigation/main_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('meal workspace edits Profile targets and undo restores them', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1024, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const MainNavigation(initialIndex: 1),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gizi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Target & batas'));
    await tester.pumpAndSettle();
    expect(find.byType(NutritionGoalsSheet), findsOneWidget);
    final increase = find.byTooltip(
      'Tambah Kalori. Tahan untuk mengubah 10 langkah.',
    );
    await tester.ensureVisible(increase);
    await tester.longPress(increase);
    await tester.pumpAndSettle();
    await tester.tap(increase);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Simpan target'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(NutritionGoalsSheet),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('Simpan target'));
    await tester.pumpAndSettle();
    expect(find.byType(NutritionGoalsSheet), findsNothing);
    expect(tester.widget<MealPlanScreen>(find.byType(MealPlanScreen)).goals, {
      Nutrient.calories: 550.0,
    });
    await tester.tap(find.text('Urungkan'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<MealPlanScreen>(find.byType(MealPlanScreen)).goals,
      isEmpty,
    );
  });
}
