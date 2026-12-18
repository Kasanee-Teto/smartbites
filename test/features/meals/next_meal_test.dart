import 'package:budget_bites/features/meals/logic/next_meal.dart';
import 'package:budget_bites/features/meals/models/planned_meal.dart';
import 'package:budget_bites/navigation/data/mock_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('next meal ignores past, eaten, unknown and other-day entries', () {
    final now = DateTime(2026, 12, 18, 10);
    final meal = mockMeals.first;
    final entries = [
      PlannedMeal(
        id: 'tomorrow',
        mealId: meal.id,
        scheduledAt: DateTime(2026, 12, 19),
      ),
      PlannedMeal(
        id: 'past',
        mealId: meal.id,
        scheduledAt: DateTime(2026, 12, 18, 7),
      ),
      PlannedMeal(
        id: 'eaten',
        mealId: meal.id,
        scheduledAt: DateTime(2026, 12, 18, 11),
        isEaten: true,
      ),
      PlannedMeal(
        id: 'unknown',
        mealId: 'missing',
        scheduledAt: DateTime(2026, 12, 18, 11),
      ),
      PlannedMeal(
        id: 'dinner',
        mealId: meal.id,
        scheduledAt: DateTime(2026, 12, 18, 19),
      ),
      PlannedMeal(
        id: 'lunch',
        mealId: meal.id,
        scheduledAt: DateTime(2026, 12, 18, 12, 30),
      ),
    ];
    expect(nextPlannedMeal(entries, [meal], now)?.id, 'lunch');
    expect(entries.first.id, 'tomorrow');
    expect(nextPlannedMeal(entries, [], now), isNull);
    expect(
      nextPlannedMeal(entries, [meal], DateTime(2026, 12, 18, 20)),
      isNull,
    );
    expect(nextPlannedMeal([], [meal], now), isNull);
  });

  test(
    'an entry at the current time remains upcoming, with stable time ties',
    () {
      final meal = mockMeals.first;
      final now = DateTime(2026, 12, 31, 12, 30);
      expect(
        nextPlannedMeal(
          [
            PlannedMeal(id: 'b', mealId: meal.id, scheduledAt: now),
            PlannedMeal(id: 'a', mealId: meal.id, scheduledAt: now),
          ],
          [meal],
          now,
        )?.id,
        'a',
      );
    },
  );
}
