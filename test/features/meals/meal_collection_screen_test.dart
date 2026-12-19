import 'package:budget_bites/core/theme/app_theme.dart';
import 'package:budget_bites/features/meals/models/meal.dart';
import 'package:budget_bites/features/meals/models/planned_meal.dart';
import 'package:budget_bites/features/meals/screens/meal_collection_screen.dart';
import 'package:budget_bites/navigation/data/mock_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final List<Meal> _meals = [
  for (final id in ['m9', 'm12', 'm15'])
    mockMeals.firstWhere((meal) => meal.id == id),
];
final List<PlannedMeal> _entries = [
  for (var i = 0; i < 3; i++)
    PlannedMeal(
      id: 'entry_$i',
      mealId: _meals[i].id,
      scheduledAt: DateTime(2026, 12, 18, [7, 12, 19][i], 30),
      servings: i == 0 ? 2 : 1,
    ),
];

void main() {
  testWidgets(
    'collection preserves real entries, scales portions and opens destinations',
    (tester) async {
      Meal? selected;
      var planOpened = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MealCollectionScreen(
            entries: _entries,
            meals: _meals,
            onOpenMealPlan: () => planOpened = true,
            onOpenMealDetail: (meal) => selected = meal,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Isi koleksi'), findsOneWidget);
      expect(find.text('Sarapan · 07:30'), findsOneWidget);
      expect(
        find.text('${_meals.first.calories * 2} kkal · 2 porsi'),
        findsOneWidget,
      );
      expect(find.text('Rp 24.000'), findsOneWidget);
      await tester.tap(find.text(_meals.first.name));
      expect(selected, same(_meals.first));
      await tester.scrollUntilVisible(
        find.text('Pindah ke halaman menu'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pindah ke halaman menu'));
      expect(planOpened, isTrue);
    },
  );

  testWidgets('empty and missing catalog entries remain actionable', (
    tester,
  ) async {
    var opened = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MealCollectionScreen(
          entries: _entries,
          meals: const [],
          onOpenMealPlan: () => opened = true,
          onOpenMealDetail: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Belum ada catatan untuk menu hari ini'),
      findsOneWidget,
    );
    await tester.tap(find.text('Pindah ke halaman menu'));
    expect(opened, isTrue);
  });

  testWidgets(
    'collection supports phone, tablet, desktop, dark mode and enlarged text',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      for (final size in [
        const Size(320, 640),
        const Size(600, 960),
        const Size(1280, 900),
      ]) {
        for (final scale in [1.0, 2.0]) {
          tester.view.physicalSize = size;
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.darkTheme,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: MealCollectionScreen(
                entries: _entries,
                meals: _meals,
                onOpenMealPlan: () {},
                onOpenMealDetail: (_) {},
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.text('Pindah ke halaman menu'),
            250,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$size, scale $scale');
        }
      }
    },
  );
}
