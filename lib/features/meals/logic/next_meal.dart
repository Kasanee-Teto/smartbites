import 'package:budget_bites/features/meals/models/meal.dart';
import 'package:budget_bites/features/meals/models/planned_meal.dart';

/// Earliest uneaten meal still scheduled for today and present in the catalog.
PlannedMeal? nextPlannedMeal(
  Iterable<PlannedMeal> entries,
  Iterable<Meal> meals,
  DateTime now,
) {
  final ids = meals.map((meal) => meal.id).toSet();
  final candidates =
      entries
          .where(
            (entry) =>
                !entry.isEaten &&
                ids.contains(entry.mealId) &&
                !entry.scheduledAt.isBefore(now) &&
                entry.scheduledAt.year == now.year &&
                entry.scheduledAt.month == now.month &&
                entry.scheduledAt.day == now.day,
          )
          .toList()
        ..sort((a, b) {
          final time = a.scheduledAt.compareTo(b.scheduledAt);
          return time == 0 ? a.id.compareTo(b.id) : time;
        });
  return candidates.firstOrNull;
}
