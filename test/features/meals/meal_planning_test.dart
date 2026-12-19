import 'package:budget_bites/features/meals/logic/meal_planning.dart';
import 'package:budget_bites/features/meals/models/meal_preferences.dart';
import 'package:budget_bites/features/meals/models/nutrition_facts.dart';
import 'package:budget_bites/features/meals/models/planned_meal.dart';
import 'package:budget_bites/features/pantry/models/pantry_item.dart';
import 'package:budget_bites/navigation/data/mock_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final catalog = {for (final meal in mockMeals) meal.id: meal};
  test('weekly variety uses distinct eligible recipes before repeating and ranks focus', () {
    final first = mockCookMeals.first;
    final meals = [
      for (var i = 0; i < 9; i++)
        first.copyWith(
          id: 'recipe_$i',
          allergens: i == 0 ? ['Kacang'] : [],
          nutrition: first.nutrition.copyWith(sodiumMilligrams: i * 100.0),
        ),
    ];
    final date = mondayOf(DateTime(2030));
    final plan = [
      for (var i = 0; i < 7; i++)
        PlannedMeal(
          id: 'slot_$i',
          mealId: meals.first.id,
          scheduledAt: calendarDay(date, i).add(const Duration(hours: 7)),
        ),
    ];
    final adapted = adaptPlanToProfile(
      plan,
      meals,
      ['Kacang'],
      const MealPreferences(),
      focus: NutritionFocus.heart,
    );
    expect(adapted.map((entry) => entry.mealId).toSet(), hasLength(7));
    expect(adapted.map((entry) => entry.mealId), [
      for (var i = 1; i <= 7; i++) 'recipe_$i',
    ]);
    expect(
      adapted.map((entry) => entry.scheduledAt),
      plan.map((entry) => entry.scheduledAt),
    );
    expect(matchesAllergy(catalog['m67']!, ['Kacang']), isTrue);
  });
  test('meal consumption scales portions, uses earliest stock and restores actual quantities', () {
    final date = DateTime(2030);
    final meal = mockCookMeals.first.copyWith(
      ingredients: ['Tempe 200g', 'Telur 1 butir', 'Bawang Putih'],
    );
    PantryItem stock(
      String id,
      String name,
      double quantity,
      String unit,
      DateTime expiry,
    ) => PantryItem(
      id: id,
      name: name,
      category: 'Protein',
      quantity: quantity,
      minQuantity: 0,
      unit: unit,
      expiryDate: expiry,
    );
    final pantry = [
      stock('later', 'Tempe Balok', 0.3, 'kg', calendarDay(date, 3)),
      stock('first', 'Tempe', 100, 'g', calendarDay(date, 1)),
      stock('expired', 'Tempe', 500, 'g', calendarDay(date, -1)),
      stock('eggs', 'Telur Ayam', 1, 'kg', date),
      stock('garlic', 'Bawang Putih', 20, 'g', date),
    ];
    final consumed = consumeMealStock(meal, 1.5, pantry, date);
    expect(consumed.deductions['first'], 100);
    expect(consumed.deductions['later'], closeTo(0.2, 0.000001));
    expect(consumed.deductions.keys, unorderedEquals(['first', 'later']));
    expect(consumed.pantry.first.quantity, closeTo(0.1, 0.000001));
    expect(consumed.pantry[1].quantity, 0);
    final restored = restoreMealStock(consumed.pantry, consumed.deductions);
    for (var i = 0; i < pantry.length; i++) {
      expect(restored[i].quantity, closeTo(pantry[i].quantity, 0.000001));
    }
    expect(
      consumeMealStock(mockBuyMeals.first, 1, pantry, date).deductions,
      isEmpty,
    );
  });

  test(
    'weekly completion fills all daily meal slots and respects allergens',
    () {
      final date = DateTime(2030);
      const profile = mockUserProfile;
      final entries = seedMealPlan(date, mockWeekPlan, mockEaten)
        ..removeAt(7)
        ..removeAt(10);
      final plan = completeWeeklyPlan(
        entries,
        mockMeals,
        profile.allergies,
        profile.planningPreferences,
        date,
      );
      expect(plan, hasLength(21));
      expect(plan.map((entry) => entry.id).toSet(), hasLength(21));
      for (var day = 0; day < 7; day++) {
        final slots = mealsOnDay(plan, calendarDay(mondayOf(date), day));
        for (final (hour, _) in dailyMealSlots) {
          expect(
            slots.where((entry) => isInMealSlot(entry.scheduledAt, hour)),
            hasLength(1),
          );
        }
      }
      for (final entry in plan.where((entry) => entry.id.startsWith('auto_'))) {
        expect(
          matchesAllergy(catalog[entry.mealId]!, profile.allergies),
          isFalse,
        );
      }
    },
  );
  test(
    'pantry coverage prioritizes stocked recipes and excludes expired stock',
    () {
      final date = DateTime(2030);
      final original = mockCookMeals.first.copyWith(
        ingredients: ['Wortel 100g'],
      );
      final alternative = original.copyWith(
        id: 'stocked',
        ingredients: ['Tempe 200g'],
      );
      final stock = PantryItem(
        id: 'stock',
        name: 'Tempe Balok',
        category: 'Protein',
        quantity: 0.2,
        minQuantity: 0,
        unit: 'kg',
        expiryDate: date,
      );
      final planned = PlannedMeal(
        id: 'planned',
        mealId: original.id,
        scheduledAt: date,
      );
      final eaten = PlannedMeal(
        id: 'eaten',
        mealId: original.id,
        scheduledAt: date,
        isEaten: true,
      );
      final entries = [planned, eaten];
      final meals = [original, alternative];
      expect(pantryCoverage(alternative, 1, [stock], date), 1);
      expect(pantryCoverage(alternative, 2, [stock], date), 0.5);
      expect(pantryCoverage(alternative, 1, [stock], calendarDay(date, 1)), 0);
      expect(
        pantryCoverage(alternative, 1, [stock.copyWith(quantity: 0)], date),
        0,
      );
      final updated = adaptPlanToProfile(
        entries,
        meals,
        [],
        const MealPreferences(),
        pantry: [stock],
        pantryAsOf: date,
      );
      expect(updated.first.mealId, alternative.id);
      expect(updated.first.scheduledAt, date);
      expect(updated.last, same(eaten));
      final excluded = alternative.copyWith(allergens: ['Kacang']);
      final filtered = adaptPlanToProfile(
        entries,
        [original, excluded],
        ['Kacang'],
        const MealPreferences(),
        pantry: [stock],
      );
      expect(filtered.first.mealId, original.id);
    },
  );
  test('profile plan replaces conflicting slots and keeps eaten history', () {
    const profile = mockUserProfile;
    final plan = seedMealPlan(DateTime(2026, 12, 19), mockWeekPlan, mockEaten);
    final adapted = adaptPlanToProfile(
      plan,
      mockMeals,
      profile.allergies,
      profile.planningPreferences,
    );
    expect(adapted, hasLength(plan.length));
    for (final entry in adapted) {
      final original = plan.firstWhere((item) => item.id == entry.id);
      expect(entry.scheduledAt, original.scheduledAt);
      if (entry.isEaten) {
        expect(entry.mealId, original.mealId);
      } else {
        final meal = catalog[entry.mealId]!;
        expect(matchesAllergy(meal, profile.allergies), isFalse);
        expect(profile.planningPreferences.matches(meal), isTrue);
        expect(meal.category, catalog[original.mealId]!.category);
      }
    }
    expect(profile.planningPreferences.hasRanking, isTrue);
  });
  test('calendar navigation crosses year and leap-day boundaries', () {
    expect(calendarDay(DateTime(2026, 12, 31), 1), DateTime(2027));
    expect(calendarDay(DateTime(2024, 2, 28), 1), DateTime(2024, 2, 29));
    expect(mondayOf(DateTime(2027, 1, 3)), DateTime(2026, 12, 28));
  });

  test('seed assigns real dates and preserves separate eaten status', () {
    final plan = seedMealPlan(DateTime(2026, 11, 4), mockWeekPlan, mockEaten);
    expect(plan, hasLength(21));
    expect(plan.first.scheduledAt, DateTime(2026, 11, 2, 7));
    expect(plan.first.isEaten, mockEaten.first.first);
    expect(plan.map((e) => e.id).toSet(), hasLength(plan.length));
    expect(mealsOnDay(plan, DateTime(2026, 11, 3)), hasLength(3));
  });

  test('portions scale nutrient totals and plan cost', () {
    final meal = mockCookMeals.first;
    final entries = [
      PlannedMeal(
        id: 'a',
        mealId: meal.id,
        scheduledAt: DateTime(2020),
        servings: 1.5,
        isEaten: true,
      ),
    ];
    expect(
      sumNutrient(entries, catalog, Nutrient.calories).value,
      meal.calories * 1.5,
    );
    expect(
      sumNutrient(entries, catalog, Nutrient.protein).value,
      meal.nutrition.proteinGrams * 1.5,
    );
    expect(plannedCost(entries, catalog), (meal.price * 1.5).round());
  });

  test('unknown nutrients and missing meals keep aggregate incomplete', () {
    final known = mockCookMeals.firstWhere(
      (m) => m.nutrition.cholesterolMilligrams != null,
    );
    final unknown = mockBuyMeals.first.copyWith(
      nutrition: const NutritionFacts(
        servingSize: '1 porsi',
        servingSizeGrams: 100,
        totalFatGrams: 5,
        saturatedFatGrams: 1,
        sodiumMilligrams: 20,
        carbohydrateGrams: 10,
        fiberGrams: 1,
        totalSugarsGrams: 2,
        proteinGrams: 5,
      ),
    );
    final entries = [
      PlannedMeal(id: 'a', mealId: known.id, scheduledAt: DateTime(2020)),
      PlannedMeal(id: 'b', mealId: unknown.id, scheduledAt: DateTime(2020)),
      PlannedMeal(id: 'c', mealId: 'missing', scheduledAt: DateTime(2020)),
    ];
    final total = sumNutrient(entries, {
      ...catalog,
      unknown.id: unknown,
    }, Nutrient.cholesterol);
    expect(total.isComplete, isFalse);
    expect(total.known, 1);
    expect(total.count, 3);
    expect(total.value, known.nutrition.cholesterolMilligrams);
    expect(sumNutrient([], catalog, Nutrient.cholesterol).count, 0);
  });

  test(
    'editing a record preserves identity and supports date and portion changes',
    () {
      final original = PlannedMeal(
        id: 'x',
        mealId: 'm1',
        scheduledAt: DateTime(2020),
        isEaten: true,
      );
      final edited = original.copyWith(
        scheduledAt: DateTime(2020, 2),
        servings: 0.5,
        isEaten: false,
      );
      expect(edited.id, original.id);
      expect(edited.isEaten, isFalse);
      expect(original.isEaten, isTrue);
      expect(edited.servings, 0.5);
    },
  );

  test(
    'focus sorting scales portions, restores time order, and keeps data',
    () {
      final day = DateTime(2020);
      final oats = mockCookMeals.first;
      final entries = [
        PlannedMeal(
          id: 'large',
          mealId: oats.id,
          scheduledAt: day,
          servings: 2,
        ),
        PlannedMeal(
          id: 'small',
          mealId: oats.id,
          scheduledAt: DateTime(2020, 1, 1, 12),
          servings: 0.5,
        ),
        PlannedMeal(id: 'unknown', mealId: 'missing', scheduledAt: day),
        PlannedMeal(
          id: 'tie',
          mealId: oats.id,
          scheduledAt: DateTime(2020, 1, 1, 13),
          servings: 0.5,
        ),
      ];
      for (final focus in [NutritionFocus.cholesterol, NutritionFocus.heart]) {
        final sorted = sortPlannedMeals(entries, catalog, focus);
        expect(sorted.map((e) => e.id), ['small', 'tie', 'large', 'unknown']);
        expect(sorted.toSet(), entries.toSet());
        expect(
          sumNutrient(sorted, catalog, Nutrient.calories).value,
          sumNutrient(entries, catalog, Nutrient.calories).value,
        );
      }
      expect(entries.first.id, 'large');
      expect(entries.first.scheduledAt, day);
      expect(
        sortPlannedMeals(
          entries,
          catalog,
          NutritionFocus.general,
        ).map((e) => e.id),
        ['large', 'unknown', 'small', 'tie'],
      );
    },
  );

  test('recipe ingredients support fractions and attached gram units', () {
    final recipe = mockCookMeals.firstWhere((m) => m.id == 'm13');
    final items = recipeGroceries(recipe, 2, 'test');
    expect(items.firstWhere((i) => i.name == 'Tomat').quantity, 1);
    final oats = recipeGroceries(mockCookMeals.first, 1.5, 'oat');
    expect(oats.firstWhere((i) => i.name == 'Oatmeal').quantity, 60);
    expect(oats.firstWhere((i) => i.name == 'Oatmeal').unit, 'g');
    expect(items.every((i) => i.price == 0 && !i.isChecked), isTrue);
    expect(recipeGroceries(mockBuyMeals.first, 1, 'buy'), isEmpty);
  });

  test(
    'every cooked mock recipe transfers and restores measured ingredients',
    () {
      final date = DateTime(2026, 12, 18);
      for (final meal in mockCookMeals) {
        final groceries = recipeGroceries(meal, 2, meal.id);
        expect(groceries, isNotEmpty, reason: meal.name);
        expect(
          groceries.every(
            (item) =>
                item.quantity.isFinite &&
                item.quantity > 0 &&
                item.unit != 'porsi',
          ),
          isTrue,
          reason: meal.name,
        );
        final pantry = [
          for (final grocery in groceries)
            PantryItem(
              id: grocery.id,
              name: grocery.name,
              category: 'Bahan',
              quantity: grocery.quantity,
              minQuantity: 0,
              unit: grocery.unit,
              expiryDate: calendarDay(date, 1),
            ),
        ];
        final consumed = consumeMealStock(meal, 1, pantry, date);
        expect(consumed.deductions.length, groceries.length, reason: meal.name);
        for (var i = 0; i < pantry.length; i++) {
          expect(
            consumed.pantry[i].quantity,
            closeTo(pantry[i].quantity / 2, 0.00001),
            reason: meal.name,
          );
        }
        final restored = restoreMealStock(consumed.pantry, consumed.deductions);
        expect(
          restored.map((item) => item.quantity),
          pantry.map((item) => item.quantity),
          reason: meal.name,
        );
      }
    },
  );
}
