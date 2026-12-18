import 'package:budget_bites/core/services/local_storage.dart';
import 'package:budget_bites/features/food_waste/models/waste_record.dart';
import 'package:budget_bites/features/grocery/models/grocery_item.dart';
import 'package:budget_bites/features/hydration/models/water_record.dart';
import 'package:budget_bites/features/insights/models/daily_log.dart';
import 'package:budget_bites/features/meals/models/meal.dart';
import 'package:budget_bites/features/meals/models/meal_preferences.dart';
import 'package:budget_bites/features/meals/models/planned_meal.dart';
import 'package:budget_bites/features/pantry/models/pantry_item.dart';
import 'package:budget_bites/features/profile/models/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LocalStorage (FR-29) unit tests', () {
    test('returns null when storage is empty', () async {
      SharedPreferences.setMockInitialValues({});
      expect(await LocalStorage.load(), isNull);
      expect(await LocalStorage.loadDarkMode(), isNull);
    });

    test('saves and restores full PersistedAppState accurately', () async {
      SharedPreferences.setMockInitialValues({});
      final sampleDate = DateTime(2026, 11, 10, 8, 30);

      final state = PersistedAppState(
        profile: const UserProfile(
          weeklyBudget: 275000,
          waterTargetMl: 2250,
          allergies: ['Kacang', 'Udang'],
          preferences: ['Hemat'],
          darkMode: true,
          avatarAsset: 'assets/images/pfp/pfp.png',
          mealPreferences: MealPreferences(
            diet: MealDiet.vegetarian,
            maxPrice: 15000,
            maxCookMinutes: 30,
          ),
        ),
        plan: [
          PlannedMeal(
            id: 'pm1',
            mealId: 'm1',
            scheduledAt: sampleDate,
            servings: 1.5,
            isEaten: true,
          ),
        ],
        grocery: const [
          GroceryItem(
            id: 'g1',
            name: 'Tempe',
            quantity: 2,
            unit: 'papan',
            price: 10000,
            isChecked: true,
            imageAsset: 'assets/images/ingredients/tempe.png',
          ),
        ],
        pantry: [
          PantryItem(
            id: 'p1',
            name: 'Telur',
            category: 'Protein',
            quantity: 6,
            minQuantity: 2,
            unit: 'butir',
            expiryDate: DateTime(2026, 11, 20),
          ),
        ],
        waterRecords: [
          WaterRecord(
            id: 'w1',
            amountMl: 300,
            time: sampleDate,
            category: DrinkCategory.juice,
            customLabel: 'Air Kelapa',
          ),
        ],
        wasteRecords: [
          WasteRecord(
            id: 'wr1',
            itemName: 'Bayam',
            portion: WastePortions.sedikit,
            reason: 'Lupa Diolah',
            estimatedLoss: 3000,
            date: sampleDate,
          ),
        ],
        dailyLogs: [
          DailyLog(
            date: sampleDate,
            waterMl: 1500,
            mealsEaten: const ['m1'],
            wasteLogged: true,
            noWasteMarked: false,
          ),
        ],
        allGroceriesMovedToPantry: true,
        celebratedBadgeIds: const {'first_step', 'smart_shopper'},
      );

      await LocalStorage.save(state);
      final restored = await LocalStorage.load();

      expect(restored, isNotNull);
      expect(restored!.profile.weeklyBudget, 275000);
      expect(restored.profile.waterTargetMl, 2250);
      expect(restored.profile.allergies, ['Kacang', 'Udang']);
      expect(restored.profile.darkMode, isTrue);
      expect(restored.profile.avatarAsset, 'assets/images/pfp/pfp.png');
      expect(restored.profile.mealPreferences.diet, MealDiet.vegetarian);
      expect(restored.profile.mealPreferences.maxPrice, 15000);
      expect(restored.profile.mealPreferences.maxCookMinutes, 30);
      expect(restored.plan.single.servings, 1.5);
      expect(restored.plan.single.isEaten, isTrue);
      expect(restored.grocery.single.isChecked, isTrue);
      expect(restored.pantry.single.name, 'Telur');
      expect(restored.waterRecords.single.customLabel, 'Air Kelapa');
      expect(restored.waterRecords.single.displayLabel, 'Air Kelapa');
      expect(restored.wasteRecords.single.estimatedLoss, 3000);
      expect(restored.dailyLogs.single.waterMl, 1500);
      expect(restored.allGroceriesMovedToPantry, isTrue);
      expect(
        restored.celebratedBadgeIds,
        containsAll(['first_step', 'smart_shopper']),
      );
      expect(await LocalStorage.loadDarkMode(), isTrue);

      await LocalStorage.clear();
      expect(await LocalStorage.load(), isNull);
      expect(await LocalStorage.loadDarkMode(), isNull);
    });

    test(
      'falls back safely to null on corrupted JSON or mismatched schema',
      () async {
        SharedPreferences.setMockInitialValues({
          'smartbites_schema_version': LocalStorage.schemaVersion,
          'smartbites_app_state': '{not valid json',
        });
        expect(await LocalStorage.load(), isNull);

        SharedPreferences.setMockInitialValues({
          'smartbites_schema_version': 999,
          'smartbites_app_state': '{}',
        });
        expect(await LocalStorage.load(), isNull);
      },
    );
  });
}
