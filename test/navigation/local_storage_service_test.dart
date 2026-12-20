import 'dart:convert';

import 'package:budget_bites/features/auth/services/local_auth_service.dart';
import 'package:budget_bites/features/food_waste/models/waste_record.dart';
import 'package:budget_bites/features/grocery/models/grocery_item.dart';
import 'package:budget_bites/features/hydration/models/water_record.dart';
import 'package:budget_bites/features/insights/models/daily_log.dart';
import 'package:budget_bites/features/meals/logic/meal_planning.dart';
import 'package:budget_bites/features/meals/models/planned_meal.dart';
import 'package:budget_bites/features/pantry/models/pantry_item.dart';
import 'package:budget_bites/navigation/data/mock_data.dart';
import 'package:budget_bites/navigation/services/local_storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const storage = LocalStorageService();
  const auth = LocalAuthService();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'round-trips versioned state snapshot including external meals',
    () async {
      final snapshot = AppStateSnapshot(
        profile: mockUserProfile.copyWith(weeklyBudget: 250000),
        plan: [
          PlannedMeal(
            id: 'p1',
            mealId: 'm1',
            scheduledAt: DateTime(2026, 12, 20, 12),
            servings: 1.5,
            isEaten: true,
          ),
        ],
        grocery: const [
          GroceryItem(
            id: 'g1',
            name: 'Telur',
            quantity: 6,
            unit: 'butir',
            price: 18000,
            packCount: 2,
            isChecked: true,
          ),
        ],
        pantry: [
          PantryItem(
            id: 'pt1',
            name: 'Tempe',
            category: 'Protein',
            quantity: 1,
            minQuantity: 0.5,
            unit: 'papan',
            unitPrice: 6000,
            expiryDate: DateTime(2026, 12, 24),
          ),
        ],
        waterRecords: [
          WaterRecord(id: 'w1', amountMl: 250, time: DateTime(2026, 12, 20, 9)),
        ],
        wasteRecords: [
          WasteRecord(
            id: 'wr1',
            itemName: 'Nasi Putih',
            portion: WastePortions.sedikit,
            reason: 'Sisa Piring',
            estimatedLoss: 3000,
            date: DateTime(2026, 12, 20),
          ),
        ],
        dailyLogs: [
          DailyLog(
            date: DateTime(2026, 12, 20),
            waterMl: 250,
            mealsEaten: const ['m1'],
            wasteLogged: true,
            noWasteMarked: false,
            externalMealsCount: 1,
            externalSpend: 15000,
          ),
        ],
        externalMeals: [
          ExternalMealLog(
            id: 'ext1',
            name: 'Warteg',
            cost: 15000,
            date: DateTime(2026, 12, 20),
            replacedPlannedMealId: 'p1',
          ),
        ],
        lastWaterMl: 500,
        nutritionFocus: NutritionFocus.budget,
        nutritionGoals: const {Nutrient.calories: 1800},
        grocerySpending: const {'2026-12-14': 18000},
      );

      expect(await storage.saveState(snapshot), isTrue);
      final result = await storage.loadState();
      expect(result.recoveredFromCorruption, isFalse);
      expect(result.snapshot, isNotNull);
      expect(result.snapshot!.grocery.single.packCount, 2);
      expect(result.snapshot!.pantry.single.unitPrice, 6000);
      expect(result.snapshot!.grocerySpending, {'2026-12-14': 18000});
      final loaded = result.snapshot!;
      expect(loaded.profile.weeklyBudget, 250000);
      expect(loaded.plan.single.id, 'p1');
      expect(loaded.grocery.single.isChecked, isTrue);
      expect(loaded.pantry.single.name, 'Tempe');
      expect(loaded.waterRecords.single.amountMl, 250);
      expect(loaded.wasteRecords.single.estimatedLoss, 3000);
      expect(loaded.dailyLogs.single.externalMealsCount, 1);
      expect(loaded.dailyLogs.single.externalSpend, 15000);
      expect(loaded.externalMeals.single.replacedPlannedMealId, 'p1');
      expect(loaded.lastWaterMl, 500);
      expect(loaded.nutritionFocus, NutritionFocus.budget);
      expect(loaded.nutritionGoals, {Nutrient.calories: 1800.0});
    },
  );

  test('corrupt JSON and mismatched schema version recover cleanly', () async {
    SharedPreferences.setMockInitialValues({
      LocalStorageService.stateKey: '{not valid json',
    });
    final corrupt = await storage.loadState();
    expect(corrupt.recoveredFromCorruption, isTrue);
    expect(corrupt.snapshot, isNull);

    SharedPreferences.setMockInitialValues({
      LocalStorageService.stateKey: jsonEncode({
        'schemaVersion': 999,
        'data': <String, Object?>{},
      }),
    });
    final outdated = await storage.loadState();
    expect(outdated.recoveredFromCorruption, isTrue);
    expect(outdated.snapshot, isNull);
  });

  test('clearAppState does not clear auth session', () async {
    await auth.loginAsDemo();
    await storage.clearAppState();
    final session = await auth.getActiveSession();
    expect(session?.email, LocalAuthService.demoEmail);
  });
}
