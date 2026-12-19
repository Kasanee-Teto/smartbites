import 'package:budget_bites/core/constants/app_routes.dart';
import 'package:budget_bites/core/theme/app_theme.dart';
import 'package:budget_bites/features/achievements/screens/achievements_screen.dart';
import 'package:budget_bites/features/grocery/screens/grocery_screen.dart';
import 'package:budget_bites/features/home/screens/home_screen.dart';
import 'package:budget_bites/features/home/widgets/featured_carousel.dart';
import 'package:budget_bites/features/hydration/screens/water_tracker_screen.dart';
import 'package:budget_bites/features/hydration/widgets/water_overview_card.dart';
import 'package:budget_bites/features/insights/screens/insight_screen.dart';
import 'package:budget_bites/features/meals/logic/meal_planning.dart';
import 'package:budget_bites/features/meals/models/planned_meal.dart';
import 'package:budget_bites/features/meals/screens/meal_collection_screen.dart';
import 'package:budget_bites/features/meals/screens/meal_detail_screen.dart';
import 'package:budget_bites/features/meals/screens/meal_plan_screen.dart';
import 'package:budget_bites/features/meals/widgets/budget_overview_card.dart';
import 'package:budget_bites/features/meals/widgets/next_meal_card.dart';
import 'package:budget_bites/features/meals/widgets/nutrition_summary.dart';
import 'package:budget_bites/features/pantry/screens/pantry_screen.dart';
import 'package:budget_bites/features/profile/widgets/nutrition_goals_sheet.dart';
import 'package:budget_bites/navigation/data/mock_data.dart';
import 'package:budget_bites/navigation/main_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Routes extends NavigatorObserver {
  final names = <String?>[];
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      names.add(route.settings.name);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      250,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('featured carousel opens nutrition targets and achievements', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const MainNavigation()),
    );
    await tester.pumpAndSettle();
    expect(find.byType(FeaturedCarousel), findsOneWidget);
    final scroll = find.byKey(const PageStorageKey('home-featured-scroll'));
    await tester.drag(scroll, const Offset(-280, 0));
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Atur target'));
    expect(find.byType(NutritionGoalsSheet), findsOneWidget);
    Navigator.of(tester.element(find.byType(NutritionGoalsSheet))).pop();
    await tester.pumpAndSettle();
    await tester.drag(scroll, const Offset(-280, 0));
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Lihat pencapaian'));
    expect(find.byType(AchievementsScreen), findsOneWidget);
  });

  testWidgets(
    'logging a planned meal consumes portions and undo restores stock',
    (tester) async {
      tester.view.physicalSize = const Size(390, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const MainNavigation(initialIndex: 2),
        ),
      );
      await tester.pumpAndSettle();
      MealPlanScreen planner() => tester.widget<MealPlanScreen>(
        find.byType(MealPlanScreen, skipOffstage: false),
      );
      GroceryScreen groceries() =>
          tester.widget<GroceryScreen>(find.byType(GroceryScreen));
      final meal = mockCookMeals.first;
      planner().onAddToGrocery(meal, 3);
      await tester.pumpAndSettle();
      final added = groceries().items
          .where((item) => item.id.startsWith('recipe_'))
          .toList();
      final expected = recipeGroceries(meal, 3, 'expected');
      expect(
        added.map((item) => (item.name, item.quantity, item.unit)),
        expected.map((item) => (item.name, item.quantity, item.unit)),
      );
      final oatmeal = added.firstWhere((item) => item.name == 'Oatmeal');
      expect(oatmeal.quantity, 120);
      double quantity() => planner().pantry
          .firstWhere((item) => item.id.startsWith('p_${oatmeal.id}_'))
          .quantity;
      for (final ingredient in added) {
        groceries().onToggleItem!(ingredient.id);
        await tester.pumpAndSettle();
      }
      groceries().onClearChecked!();
      await tester.pumpAndSettle();
      final entry = PlannedMeal(
        id: 'consumption-test',
        mealId: mockCookMeals.first.id,
        scheduledAt: calendarDay(DateTime.now()),
        servings: 2,
      );
      planner().onSave(entry);
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Menu'));
      await _tap(tester, find.text('Gizi'));
      NutritionSummary summary() =>
          tester.widget<NutritionSummary>(find.byType(NutritionSummary));
      expect(summary().entries.any((item) => item.id == entry.id), isFalse);
      final eaten = entry.copyWith(isEaten: true);
      planner().onSave(eaten);
      await tester.pumpAndSettle();
      expect(quantity(), 40);
      expect(
        summary().entries.firstWhere((item) => item.id == entry.id).servings,
        2,
      );
      final catalog = {for (final item in summary().meals) item.id: item};
      expect(
        sumNutrient(
          summary().entries.where((item) => item.id == entry.id),
          catalog,
          Nutrient.calories,
        ).value,
        meal.calories * 2,
      );
      planner().onSave(eaten);
      await tester.pumpAndSettle();
      expect(quantity(), 40);
      await _tap(tester, find.text('Urungkan'));
      expect(quantity(), 120);
      expect(summary().entries.any((item) => item.id == entry.id), isFalse);
      expect(
        planner().entries.firstWhere((item) => item.id == entry.id).isEaten,
        isFalse,
      );
      planner().onSave(eaten);
      await tester.pumpAndSettle();
      planner().onSave(eaten.copyWith(servings: 1));
      await tester.pumpAndSettle();
      expect(quantity(), 80);
      planner().onSave(entry.copyWith(servings: 1));
      await tester.pumpAndSettle();
      expect(quantity(), 120);
    },
  );

  testWidgets(
    'grocery transfer replans from pantry and undo restores the plan',
    (tester) async {
      tester.view.physicalSize = const Size(390, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const MainNavigation(initialIndex: 2),
        ),
      );
      await tester.pumpAndSettle();
      MealPlanScreen planner() => tester.widget<MealPlanScreen>(
        find.byType(MealPlanScreen, skipOffstage: false),
      );
      GroceryScreen groceries() =>
          tester.widget<GroceryScreen>(find.byType(GroceryScreen));
      final before = planner().entries.map((entry) => entry.mealId).toList();
      final pantryBefore = planner().pantry.length;
      final ingredients = recipeGroceries(mockCookMeals.first, 2, 'purchase');
      for (final ingredient in ingredients) {
        groceries().onAddItem!(ingredient.copyWith(isChecked: true));
        await tester.pumpAndSettle();
      }
      final checked = groceries().items.where((item) => item.isChecked).length;
      groceries().onClearChecked!();
      await tester.pumpAndSettle();
      expect(planner().pantry.length, pantryBefore + checked);
      final after = planner().entries.map((entry) => entry.mealId).toList();
      expect(after, isNot(before));
      expect(after, hasLength(before.length));
      await _tap(tester, find.text('Urungkan'));
      expect(planner().pantry.length, pantryBefore);
      expect(planner().entries.map((entry) => entry.mealId), before);
    },
  );

  testWidgets('next meal remains consistent across the navigation breakpoint', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const MainNavigation()),
    );
    await tester.pumpAndSettle();
    final before = tester
        .widgetList<NextMealCard>(find.byType(NextMealCard))
        .map((card) => card.entry.id)
        .toList();
    tester.view.physicalSize = const Size(768, 1000);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(
      tester
          .widgetList<NextMealCard>(find.byType(NextMealCard))
          .map((card) => card.entry.id),
      before,
    );
    expect(find.byType(ChoiceChip), findsNothing);
  });

  testWidgets(
    'Home routes to collection, detail, insights, water and shared pantry',
    (tester) async {
      final routes = _Routes();
      tester.view.physicalSize = const Size(390, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          navigatorObservers: [routes],
          home: const MainNavigation(),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Lihat koleksi'));
      expect(find.byType(MealCollectionScreen), findsOneWidget);
      expect(routes.names.last, AppRoutes.mealCollection);
      await _tap(tester, find.byTooltip('Kembali ke Beranda'));
      expect(find.byType(HomeScreen), findsOneWidget);
      await _tap(tester, find.text('Lihat koleksi'));
      final collection = tester.widget<MealCollectionScreen>(
        find.byType(MealCollectionScreen),
      );
      final selected = collection.meals.firstWhere(
        (meal) => meal.id == collection.entries.first.mealId,
      );
      await _tap(tester, find.text(selected.name));
      expect(find.byType(MealDetailScreen), findsOneWidget);
      expect(routes.names.last, AppRoutes.mealDetail);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(MealCollectionScreen), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byTooltip('Kembali ke Beranda'),
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      await _tap(tester, find.byTooltip('Kembali ke Beranda'));
      await _tap(tester, find.byType(BudgetOverviewCard));
      expect(find.byType(InsightScreen), findsOneWidget);
      expect(routes.names.last, AppRoutes.insight);
      await _tap(tester, find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      await _tap(tester, find.byType(WaterOverviewCard));
      expect(find.byType(WaterTrackerScreen), findsOneWidget);
      await _tap(
        tester,
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Beranda'),
        ),
      );
      await _tap(tester, find.text('Buka pantry'));
      expect(find.byType(PantryScreen), findsOneWidget);
      expect(routes.names.last, AppRoutes.pantry);
      final pantry = tester.widget<PantryScreen>(find.byType(PantryScreen));
      final first = pantry.items.first;
      pantry.onUpdateItem!(first.copyWith(quantity: 0));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<PantryScreen>(find.byType(PantryScreen))
            .items
            .first
            .quantity,
        0,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<HomeScreen>(find.byType(HomeScreen))
            .pantryItems
            .first
            .quantity,
        0,
      );
      await _tap(tester, find.text('Lihat koleksi'));
      await _tap(tester, find.text('Pindah ke halaman menu'));
      expect(find.byType(MealCollectionScreen), findsNothing);
      expect(find.byType(MealPlanScreen), findsOneWidget);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        1,
      );
    },
  );
}
