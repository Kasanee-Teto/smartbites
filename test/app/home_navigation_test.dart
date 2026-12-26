import 'package:budget_bites/core/constants/app_routes.dart';
import 'package:budget_bites/core/theme/app_theme.dart';
import 'package:budget_bites/core/utils/formatters.dart';
import 'package:budget_bites/core/widgets/asset_image.dart';
import 'package:budget_bites/features/achievements/screens/achievements_screen.dart';
import 'package:budget_bites/features/food_waste/screens/food_waste_screen.dart';
import 'package:budget_bites/features/grocery/models/grocery_item.dart';
import 'package:budget_bites/features/grocery/screens/grocery_screen.dart';
import 'package:budget_bites/features/grocery/widgets/grocery_item_tile.dart';
import 'package:budget_bites/features/home/screens/home_screen.dart';
import 'package:budget_bites/features/home/widgets/quick_log_sheet.dart';
import 'package:budget_bites/features/hydration/screens/water_tracker_screen.dart';
import 'package:budget_bites/features/insights/screens/insight_screen.dart';
import 'package:budget_bites/features/insights/widgets/streak_card.dart';
import 'package:budget_bites/features/meals/logic/meal_planning.dart';
import 'package:budget_bites/features/meals/models/planned_meal.dart';
import 'package:budget_bites/features/meals/screens/meal_detail_screen.dart';
import 'package:budget_bites/features/meals/screens/meal_plan_screen.dart';
import 'package:budget_bites/features/meals/widgets/budget_card.dart';
import 'package:budget_bites/features/meals/widgets/nutrition_summary.dart';
import 'package:budget_bites/features/pantry/screens/pantry_screen.dart';
import 'package:budget_bites/navigation/data/mock_data.dart';
import 'package:budget_bites/navigation/main_navigation.dart';
import 'package:budget_bites/navigation/services/local_storage_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  for (final width in [390.0, 800.0]) {
    testWidgets('recipe button fills grocery cards at width $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const MainNavigation()),
      );
      await tester.pumpAndSettle();
      final recipe = mockCookMeals.firstWhere((meal) => meal.id == 'm13');
      tester.widget<HomeScreen>(find.byType(HomeScreen)).onOpenMealDetail!(
        recipe,
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Tambah bahan ke belanja'));
      await tester.pageBack();
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Belanja'));

      final groceries = tester.widget<GroceryScreen>(
        find.byType(GroceryScreen),
      );
      final added = groceries.items.where(
        (item) => item.id.startsWith('recipe_'),
      );
      expect(added, hasLength(8));
      expect(added.every((item) => item.price > 0), isTrue);
      final egg = added.firstWhere((item) => item.name == 'Telur');
      final card = find.byKey(ValueKey(egg.id));
      await tester.scrollUntilVisible(
        card,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<GroceryItemTile>(card).item.imageAsset,
        'assets/images/ingredients/telur_ayam.jpg',
      );
      expect(
        find.descendant(of: card, matching: find.text('1 butir')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('Rp 1.400')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('saved recipe grocery rows receive missing data on load', (
    tester,
  ) async {
    const oldEgg = GroceryItem(
      id: 'recipe_old_0',
      name: 'Telur',
      quantity: 1,
      unit: 'butir',
      price: 0,
    );
    final saved = await const LocalStorageService().saveState(
      AppStateSnapshot(
        profile: mockUserProfile,
        plan: const [],
        grocery: [
          oldEgg,
          oldEgg.copyWith(id: 'recipe_old_1', price: 2000),
        ],
        pantry: const [],
        waterRecords: const [],
        wasteRecords: const [],
        dailyLogs: const [],
        externalMeals: const [],
        lastWaterMl: 250,
        nutritionFocus: NutritionFocus.general,
        nutritionGoals: const {},
      ),
    );
    expect(saved, isTrue);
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
    final rows = tester.widget<GroceryScreen>(find.byType(GroceryScreen)).items;
    expect(rows.map((row) => row.price), [1400, 2000]);
    expect(
      rows.map((row) => row.imageAsset),
      everyElement('assets/images/ingredients/telur_ayam.jpg'),
    );
  });

  testWidgets('checkout values reach both waste logging flows and undo', (
    tester,
  ) async {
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
    GroceryScreen groceries() =>
        tester.widget<GroceryScreen>(find.byType(GroceryScreen));
    final selectedIds = groceries().items
        .where((item) => item.isChecked)
        .map((item) => item.id)
        .toList();
    for (final id in selectedIds) {
      groceries().onToggleItem!(id);
      await tester.pumpAndSettle();
    }
    final garlic = groceries().items.firstWhere(
      (item) => item.name == 'Bawang Putih',
    );
    groceries().onToggleItem!(garlic.id);
    await tester.pumpAndSettle();
    final purchase = groceries().items
        .firstWhere((item) => item.id == garlic.id)
        .withPackCount(2);
    groceries().onUpdateItem!(purchase);
    await tester.pumpAndSettle();
    groceries().onClearChecked!();
    await tester.pumpAndSettle();
    expect(groceries().spentThisWeek, purchase.price);
    final pantry = groceries().pantryView! as PantryScreen;
    expect(pantry.suggestions, isNotEmpty);
    expect(pantry.suggestions.every((recipe) => recipe.coverage > 0), isTrue);
    final batches = pantry.items
        .where((item) => item.name == garlic.name)
        .toList();
    expect(batches, hasLength(2));
    expect(batches.last.quantity, purchase.quantity);
    expect(batches.last.price, purchase.price);
    expect(batches.last.imageAsset, purchase.imageAsset);
    final totalValue = batches.fold<int>(0, (sum, item) => sum + item.price);
    final suggestion = pantry.suggestions.first;
    await _tap(tester, find.text('Pantry / Stok'));
    await _tap(tester, find.text('Masak dari stok'));
    await _tap(tester, find.text(suggestion.name));
    expect(
      tester.widget<MealDetailScreen>(find.byType(MealDetailScreen)).meal.name,
      suggestion.name,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Beranda'));
    HomeScreen home() => tester.widget<HomeScreen>(find.byType(HomeScreen));
    final beforeCount = home().todayWasteCount;
    final beforeLoss = home().monthlyWasteLoss;
    await _tap(
      tester,
      find.widgetWithText(FloatingActionButton, 'Catat Cepat'),
    );
    final sheet = find.byType(QuickLogSheet);
    await _tap(
      tester,
      find.descendant(of: sheet, matching: find.text('Sisa Makanan')),
    );
    final entries = tester.widget<QuickLogSheet>(sheet).pantryEntries;
    expect(
      entries.where((item) => item.name == garlic.name).single.basePrice,
      totalValue,
    );
    await _tap(tester, find.textContaining('Lihat semua'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Cari bahan pantry'),
      garlic.name,
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<AssetImageWithFallback>(
            find.descendant(
              of: sheet,
              matching: find.byType(AssetImageWithFallback),
            ),
          )
          .assetPath,
      batches.first.imageAsset,
    );
    await _tap(
      tester,
      find.descendant(
        of: sheet,
        matching: find.widgetWithText(InkWell, garlic.name),
      ),
    );
    final totalGarlicQty = batches.fold<double>(
      0,
      (sum, item) => sum + item.quantity,
    );
    final halfGarlicQty = totalGarlicQty / 2;
    final inlineQtyField = find.descendant(
      of: sheet,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.suffixText == garlic.unit,
      ),
    );
    await tester.ensureVisible(inlineQtyField);
    await tester.enterText(inlineQtyField, halfGarlicQty.toString());
    await tester.pumpAndSettle();
    await _tap(
      tester,
      find.descendant(of: sheet, matching: find.text('Catat')),
    );
    expect(home().todayWasteCount, beforeCount + 1);
    expect(home().monthlyWasteLoss, beforeLoss + (totalValue / 2).round());
    expect(
      home().pantryItems
          .where((item) => item.name == garlic.name)
          .fold<double>(0, (sum, item) => sum + item.quantity),
      halfGarlicQty,
    );
    await _tap(tester, find.text('Urungkan'));
    expect(home().todayWasteCount, beforeCount);
    expect(home().monthlyWasteLoss, beforeLoss);
    expect(
      home().pantryItems
          .where((item) => item.name == garlic.name)
          .fold<double>(0, (sum, item) => sum + item.quantity),
      batches.fold<double>(0, (sum, item) => sum + item.quantity),
    );
    await _tap(tester, find.text('Sisa Makanan'));
    await _tap(tester, find.byType(DropdownButtonFormField<String>));
    await _tap(tester, find.text(garlic.name).last);
    final qtyField = find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.suffixText == garlic.unit,
    );
    final halfBatchQty = batches.first.quantity / 2;
    await tester.enterText(
      qtyField,
      halfBatchQty == halfBatchQty.roundToDouble()
          ? halfBatchQty.toInt().toString()
          : halfBatchQty.toString(),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(formatRupiah((batches.first.price / 2).round())),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('waste recorded from pantry reduces stock and undo restores it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MainNavigation(clock: () => DateTime(2026, 10, 20)),
      ),
    );
    await tester.pumpAndSettle();
    HomeScreen home() =>
        tester.widget<HomeScreen>(find.byType(HomeScreen, skipOffstage: false));
    double eggs() =>
        home().pantryItems.firstWhere((item) => item.id == 'p1').quantity;
    final before = eggs();
    home().onOpenFoodWaste!();
    await tester.pumpAndSettle();
    await _tap(tester, find.byType(DropdownButtonFormField<String>));
    await _tap(tester, find.text('Telur Ayam').last);
    final qtyField = find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.suffixText == 'butir',
    );
    await tester.enterText(qtyField, '${(before / 2).round()}');
    await tester.pumpAndSettle();
    expect(find.text('Rp 3.400'), findsOneWidget);
    await _tap(tester, find.text('Catat Makanan Terbuang').last);
    expect(eggs(), before / 2);
    final waste = tester.widget<FoodWasteScreen>(find.byType(FoodWasteScreen));
    expect(waste.records.last.itemName, 'Telur Ayam');
    expect(waste.records.last.estimatedLoss, 3400);
    await _tap(tester, find.text('Urungkan'));
    expect(eggs(), before);
  });

  testWidgets('Home StreakCard opens AchievementsScreen', (tester) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const MainNavigation()),
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.byType(StreakCard));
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
      expect(added.every((item) => item.price > 0), isTrue);
      expect(added.every((item) => item.imageAsset.isNotEmpty), isTrue);
      final oatmeal = added.firstWhere((item) => item.name == 'Oatmeal');
      expect(oatmeal.quantity, 120);
      double quantity() => planner().pantry
          .firstWhere((item) => item.id.startsWith('p_${oatmeal.id}_'))
          .quantity;
      for (final ingredient in added) {
        groceries().onToggleItem!(ingredient.id);
        await tester.pumpAndSettle();
      }
      final purchaseCost = groceries().items
          .where((item) => item.isChecked)
          .fold<int>(0, (sum, item) => sum + item.price);
      groceries().onClearChecked!();
      await tester.pumpAndSettle();
      expect(groceries().spentThisWeek, purchaseCost);
      final transferred = planner().pantry.firstWhere(
        (item) => item.id.startsWith('p_${oatmeal.id}_'),
      );
      expect(transferred.price, oatmeal.price);
      expect(transferred.imageAsset, oatmeal.imageAsset);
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
      final previousSpend = groceries().spentThisWeek;
      groceries().onClearChecked!();
      await tester.pumpAndSettle();
      expect(planner().pantry.length, pantryBefore + checked);
      final after = planner().entries.map((entry) => entry.mealId).toList();
      expect(after, isNot(before));
      expect(after, hasLength(before.length));
      await _tap(tester, find.text('Urungkan'));
      expect(groceries().spentThisWeek, previousSpend);
      expect(planner().pantry.length, pantryBefore);
      expect(planner().entries.map((entry) => entry.mealId), before);
    },
  );

  testWidgets(
    'grocery checkout opens expiry sheet, cancels safely, confirms custom expiry and undoes',
    (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const MainNavigation()),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Belanja'));
      GroceryScreen groceries() =>
          tester.widget<GroceryScreen>(find.byType(GroceryScreen));
      final checkedItems = groceries().items
          .where((item) => item.isChecked)
          .toList();
      final checkedCount = checkedItems.length;
      final checkedCost = checkedItems.fold<int>(
        0,
        (sum, item) => sum + item.price,
      );
      final pantryBefore =
          (groceries().pantryView! as PantryScreen).items.length;
      HomeScreen home() => tester.widget<HomeScreen>(
        find.byType(HomeScreen, skipOffstage: false),
      );
      final homeGroceryBefore = home().weeklyGrocerySpend;
      final homeSpentBefore = home().currentSpent;

      // Tap Konfirmasi belanja -> sheet opens
      final checkout = find.text('Konfirmasi belanja ($checkedCount)');
      await _tap(tester, checkout);
      expect(find.text('Atur tanggal kadaluarsa'), findsOneWidget);

      // Cancel does not move item
      await _tap(tester, find.text('Batal'));
      expect(find.text('Atur tanggal kadaluarsa'), findsNothing);
      expect(
        (groceries().pantryView! as PantryScreen).items.length,
        pantryBefore,
      );
      expect(home().weeklyGrocerySpend, homeGroceryBefore);

      // Re-open and confirm -> items moved with category & Home/Belanja share actual spend
      await _tap(tester, checkout);
      expect(find.text('Atur tanggal kadaluarsa'), findsOneWidget);
      await _tap(tester, find.text('Simpan ke Pantry ($checkedCount)'));
      final pantryAfter = (groceries().pantryView! as PantryScreen).items;
      expect(pantryAfter.length, pantryBefore + checkedCount);
      expect(
        pantryAfter
            .where((item) => item.name == 'Cabai Rawit Merah')
            .last
            .category,
        'Bumbu',
      );
      expect(
        pantryAfter.where((item) => item.name == 'Telur Ayam').last.category,
        'Protein',
      );
      expect(home().weeklyGrocerySpend, homeGroceryBefore + checkedCost);
      expect(home().currentSpent, homeSpentBefore + checkedCost);
      expect(groceries().spentThisWeek, home().currentSpent);

      await _tap(tester, find.text('Urungkan'));
      expect(
        (groceries().pantryView! as PantryScreen).items.length,
        pantryBefore,
      );
      expect(home().weeklyGrocerySpend, homeGroceryBefore);
      expect(home().currentSpent, homeSpentBefore);
      expect(groceries().spentThisWeek, homeSpentBefore);
    },
  );

  testWidgets(
    'Home routes to detail, insights, dedicated water & food waste, and shared pantry',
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

      // Open Meal Detail directly from Home's Menu Hari Ini
      final home = tester.widget<HomeScreen>(find.byType(HomeScreen));
      final firstMeal = home.todayMeals.first;
      await _tap(tester, find.text(firstMeal.name));
      expect(find.byType(MealDetailScreen), findsOneWidget);
      expect(routes.names.last, AppRoutes.mealDetail);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Open InsightScreen from BudgetCard
      await _tap(tester, find.byType(BudgetCard));
      expect(find.byType(InsightScreen), findsOneWidget);
      expect(routes.names.last, AppRoutes.insight);
      await _tap(tester, find.byIcon(Icons.arrow_back));

      // Open dedicated WaterTrackerScreen route from Home summary card
      await _tap(tester, find.text('Air Minum'));
      expect(find.byType(WaterTrackerScreen), findsOneWidget);
      expect(routes.names.last, AppRoutes.waterTracker);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Open dedicated FoodWasteScreen route from Home summary card
      await _tap(tester, find.text('Sisa Makanan'));
      expect(find.byType(FoodWasteScreen), findsOneWidget);
      expect(routes.names.last, AppRoutes.foodWaste);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Open shared PantryScreen
      await _tap(tester, find.text('Buka pantry'));
      expect(find.byType(PantryScreen), findsOneWidget);
      expect(routes.names.last, AppRoutes.pantry);
      final pantry = tester.widget<PantryScreen>(find.byType(PantryScreen));
      final first = pantry.items.first;
      expect(find.byIcon(Icons.add), findsNothing);
      expect(find.byIcon(Icons.remove), findsNothing);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<HomeScreen>(find.byType(HomeScreen))
            .pantryItems
            .first
            .quantity,
        first.quantity,
      );
    },
  );
}
