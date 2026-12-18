import 'package:budget_bites/core/constants/app_routes.dart';
import 'package:budget_bites/core/theme/app_theme.dart';
import 'package:budget_bites/features/home/screens/home_screen.dart';
import 'package:budget_bites/features/hydration/screens/water_tracker_screen.dart';
import 'package:budget_bites/features/hydration/widgets/water_overview_card.dart';
import 'package:budget_bites/features/insights/screens/insight_screen.dart';
import 'package:budget_bites/features/meals/screens/meal_collection_screen.dart';
import 'package:budget_bites/features/meals/screens/meal_detail_screen.dart';
import 'package:budget_bites/features/meals/screens/meal_plan_screen.dart';
import 'package:budget_bites/features/meals/widgets/budget_overview_card.dart';
import 'package:budget_bites/features/meals/widgets/next_meal_card.dart';
import 'package:budget_bites/features/pantry/screens/pantry_screen.dart';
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
      await _tap(tester, find.text('Pindah halaman menu'));
      expect(find.byType(MealCollectionScreen), findsNothing);
      expect(find.byType(MealPlanScreen), findsOneWidget);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        1,
      );
    },
  );
}
