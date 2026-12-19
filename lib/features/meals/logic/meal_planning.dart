// Owner: Jessica | Shared calculations for planner, diary, and nutrition.

import 'package:budget_bites/features/grocery/models/grocery_item.dart';
import 'package:budget_bites/features/meals/models/meal.dart';
import 'package:budget_bites/features/meals/models/meal_preferences.dart';
import 'package:budget_bites/features/meals/models/planned_meal.dart';
import 'package:budget_bites/features/pantry/models/pantry_item.dart';

enum NutritionFocus {
  general('Umum'),
  cholesterol('Kolesterol'),
  heart('Jantung'),
  budget('Hemat'),
  protein('Tinggi Protein');

  NutritionFocus(this.label);
  final String label;

  String get orderLabel => switch (this) {
    general => 'waktu makan',
    cholesterol => 'lemak jenuh terendah',
    heart => 'natrium terendah',
    budget => 'harga terendah',
    protein => 'protein tertinggi',
  };

  double? rankValue(Meal meal) => switch (this) {
    general => null,
    cholesterol => meal.nutrition.saturatedFatGrams,
    heart => meal.nutrition.sodiumMilligrams,
    budget => meal.price.toDouble(),
    protein => -meal.nutrition.proteinGrams,
  };
}

enum Nutrient {
  calories('Kalori', 'kkal'),
  protein('Protein', 'g'),
  carbs('Karbohidrat', 'g'),
  fat('Lemak total', 'g', isLimit: true),
  saturatedFat('Lemak jenuh', 'g', isLimit: true),
  transFat('Lemak trans', 'g', isLimit: true),
  fiber('Serat', 'g'),
  sugar('Gula total', 'g', isLimit: true),
  addedSugar('Gula tambahan', 'g', isLimit: true),
  sodium('Natrium', 'mg', isLimit: true),
  cholesterol('Kolesterol', 'mg', isLimit: true),
  vitaminD('Vitamin D', 'mcg'),
  calcium('Kalsium', 'mg'),
  iron('Zat besi', 'mg'),
  potassium('Kalium', 'mg');

  Nutrient(this.label, this.unit, {this.isLimit = false});
  final String label;
  final String unit;
  final bool isLimit;

  double? amount(Meal meal) {
    final n = meal.nutrition;
    return switch (this) {
      calories => meal.calories.toDouble(),
      protein => n.proteinGrams,
      carbs => n.carbohydrateGrams,
      fat => n.totalFatGrams,
      saturatedFat => n.saturatedFatGrams,
      transFat => n.transFatGrams,
      fiber => n.fiberGrams,
      sugar => n.totalSugarsGrams,
      addedSugar => n.addedSugarsGrams,
      sodium => n.sodiumMilligrams,
      cholesterol => n.cholesterolMilligrams,
      vitaminD => n.vitaminDMicrograms,
      calcium => n.calciumMilligrams,
      iron => n.ironMilligrams,
      potassium => n.potassiumMilligrams,
    };
  }
}

class NutrientTotal {
  const NutrientTotal(this.value, this.known, this.count);
  final double value;
  final int known;
  final int count;
  bool get isComplete => known == count;
}

DateTime calendarDay(DateTime date, [int offset = 0]) =>
    DateTime(date.year, date.month, date.day + offset);

DateTime mondayOf(DateTime date) => calendarDay(date, 1 - date.weekday);

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

const shortDays = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
const monthNames = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

String mealDateLabel(DateTime date) =>
    '${date.day} ${monthNames[date.month - 1]} ${date.year}';

String mealTimeLabel(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}.'
    '${date.minute.toString().padLeft(2, '0')}';

String nutrientNumber(double value) => value == value.roundToDouble()
    ? value.toInt().toString()
    : value.toStringAsFixed(1).replaceAll('.', ',');

List<PlannedMeal> seedMealPlan(
  DateTime today,
  List<List<String>> week,
  List<List<bool>> eaten,
) {
  final monday = mondayOf(today);
  const hours = [7, 12, 19];
  return [
    for (var day = 0; day < week.length; day++)
      for (var slot = 0; slot < week[day].length && slot < 3; slot++)
        PlannedMeal(
          id: 'seed_${day}_$slot',
          mealId: week[day][slot],
          scheduledAt: DateTime(
            monday.year,
            monday.month,
            monday.day + day,
            hours[slot],
          ),
          isEaten:
              day < eaten.length &&
              slot < eaten[day].length &&
              eaten[day][slot],
        ),
  ];
}

List<PlannedMeal> mealsOnDay(List<PlannedMeal> entries, DateTime day) =>
    entries.where((e) => sameDay(e.scheduledAt, day)).toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

List<PlannedMeal> sortPlannedMeals(
  Iterable<PlannedMeal> entries,
  Map<String, Meal> catalog,
  NutritionFocus focus,
) {
  return entries.toList()..sort((a, b) {
    if (focus != NutritionFocus.general) {
      final mealA = catalog[a.mealId];
      final mealB = catalog[b.mealId];
      final amountA = mealA == null ? null : focus.rankValue(mealA);
      final amountB = mealB == null ? null : focus.rankValue(mealB);
      if (amountA == null && amountB != null) return 1;
      if (amountA != null && amountB == null) return -1;
      if (amountA != null && amountB != null) {
        final comparison = (amountA * a.servings).compareTo(
          amountB * b.servings,
        );
        if (comparison != 0) return comparison;
      }
    }
    final time = a.scheduledAt.compareTo(b.scheduledAt);
    return time != 0 ? time : a.id.compareTo(b.id);
  });
}

NutrientTotal sumNutrient(
  Iterable<PlannedMeal> entries,
  Map<String, Meal> catalog,
  Nutrient nutrient,
) {
  var value = 0.0;
  var known = 0;
  var count = 0;
  for (final entry in entries) {
    count++;
    final meal = catalog[entry.mealId];
    final amount = meal == null ? null : nutrient.amount(meal);
    if (amount != null) {
      known++;
      value += amount * entry.servings;
    }
  }
  return NutrientTotal(value, known, count);
}

int plannedCost(Iterable<PlannedMeal> entries, Map<String, Meal> catalog) =>
    entries
        .fold<double>(
          0,
          (sum, e) => sum + (catalog[e.mealId]?.price ?? 0) * e.servings,
        )
        .round();

bool matchesAllergy(Meal meal, List<String> allergies) =>
    meal.allergens.any((tag) {
      final normalized = tag.toLowerCase();
      return allergies.any((allergy) {
        final value = allergy.toLowerCase();
        return value == normalized ||
            (value == 'gluten' && normalized == 'gandum') ||
            (value == 'seafood' &&
                const [
                  'ikan',
                  'udang',
                  'kepiting',
                  'kerang',
                  'moluska',
                ].contains(normalized));
      });
    });

List<Meal> rankProfileMeals(
  Iterable<Meal> meals,
  MealPreferences preferences, {
  List<PantryItem> pantry = const [],
  DateTime? date,
  double servings = 1,
  NutritionFocus focus = NutritionFocus.general,
}) {
  final choices = meals.toList();
  final coverage = date == null || pantry.isEmpty
      ? <String, double>{}
      : {
          for (final meal in choices)
            meal.id: pantryCoverage(meal, servings, pantry, date),
        };
  if (!preferences.hasRanking &&
      coverage.isEmpty &&
      focus == NutritionFocus.general) {
    return choices;
  }
  final positions = {for (final (i, meal) in choices.indexed) meal.id: i};
  int score(Meal meal) =>
      choices
          .where(
            (other) => preferences.preferLowPrice && other.price < meal.price,
          )
          .length +
      choices
          .where(
            (other) =>
                preferences.preferHighProtein &&
                other.nutrition.proteinGrams > meal.nutrition.proteinGrams,
          )
          .length +
      choices
          .where(
            (other) =>
                preferences.preferLowCalories && other.calories < meal.calories,
          )
          .length +
      choices.where((other) {
        final value = focus.rankValue(meal);
        final otherValue = focus.rankValue(other);
        return otherValue != null && (value == null || otherValue < value);
      }).length;
  final scores = {for (final meal in choices) meal.id: score(meal)};
  return choices..sort((a, b) {
    final stock = (coverage[b.id] ?? 0).compareTo(coverage[a.id] ?? 0);
    if (stock != 0) return stock;
    final order = scores[a.id]!.compareTo(scores[b.id]!);
    if (order != 0) return order;
    return preferences.hasRanking || focus != NutritionFocus.general
        ? a.id.compareTo(b.id)
        : positions[a.id]!.compareTo(positions[b.id]!);
  });
}

List<PlannedMeal> adaptPlanToProfile(
  List<PlannedMeal> entries,
  List<Meal> meals,
  List<String> allergies,
  MealPreferences preferences, {
  List<PantryItem> pantry = const [],
  DateTime? pantryAsOf,
  NutritionFocus focus = NutritionFocus.general,
  List<PlannedMeal> history = const [],
}) {
  final catalog = {for (final meal in meals) meal.id: meal};
  final eligible = meals.where(
    (meal) => preferences.matches(meal) && !matchesAllergy(meal, allergies),
  );
  final result = entries.where((entry) => entry.isEaten).toList();
  final upcoming = entries.where((entry) => !entry.isEaten).toList()
    ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  for (final entry in upcoming) {
    final meal = catalog[entry.mealId];
    if (meal == null) continue;
    final stockDate = pantryAsOf ?? entry.scheduledAt;
    final usePantry = !calendarDay(entry.scheduledAt)
        .isBefore(calendarDay(stockDate));
    final choices = rankProfileMeals(
      eligible.where((candidate) => candidate.category == meal.category),
      preferences,
      pantry: usePantry ? pantry : const [],
      date: entry.scheduledAt,
      servings: entry.servings,
      focus: focus,
    );
    if (choices.isEmpty) continue;
    final hasStock =
        usePantry &&
        pantryCoverage(
              choices.first,
              entry.servings,
              pantry,
              entry.scheduledAt,
            ) >
            0;
    final preferred = _variedMeal(
      choices,
      [...history, ...result],
      entry.scheduledAt,
      existingId:
          !hasStock &&
              !preferences.hasRanking &&
              focus == NutritionFocus.general
          ? entry.mealId
          : null,
    );
    result.add(entry.copyWith(mealId: preferred.id));
  }
  final byId = {for (final entry in result) entry.id: entry};
  return [
    for (final entry in entries)
      if (byId.containsKey(entry.id)) byId[entry.id]!,
  ];
}

/// Rotate through the best-ranked, eligible recipes before repeating a dish.
/// A week can contain seven standard slots of each category.
Meal _variedMeal(
  List<Meal> ranked,
  List<PlannedMeal> entries,
  DateTime date, {
  String? existingId,
}) {
  final week = mondayOf(date);
  final counts = <String, int>{};
  for (final entry in entries.where(
    (entry) => sameDay(mondayOf(entry.scheduledAt), week),
  )) {
    counts.update(entry.mealId, (count) => count + 1, ifAbsent: () => 1);
  }
  final existing = ranked.where((meal) => meal.id == existingId).firstOrNull;
  if (existing != null && (counts[existing.id] ?? 0) == 0) return existing;
  final shortlist = ranked.take(7).toList();
  final lowest = shortlist
      .map((meal) => counts[meal.id] ?? 0)
      .reduce((a, b) => a < b ? a : b);
  final leastUsed = shortlist.where((meal) => (counts[meal.id] ?? 0) == lowest);
  return leastUsed.where((meal) => meal.id == existingId).firstOrNull ??
      leastUsed.first;
}

const dailyMealSlots = [
  (7, 'Sarapan'),
  (12, 'Makan Siang'),
  (19, 'Makan Malam'),
];

bool isInMealSlot(DateTime time, int slotHour) => switch (slotHour) {
  7 => time.hour < 11,
  12 => time.hour >= 11 && time.hour < 18,
  19 => time.hour >= 18,
  _ => false,
};

/// Fills missing standard slots without changing existing scheduled records.
List<PlannedMeal> completeWeeklyPlan(
  List<PlannedMeal> entries,
  List<Meal> meals,
  List<String> allergies,
  MealPreferences preferences,
  DateTime weekOf, {
  List<PantryItem> pantry = const [],
  DateTime? fromDate,
  NutritionFocus focus = NutritionFocus.general,
}) {
  final result = List<PlannedMeal>.of(entries);
  final eligible = meals.where(
    (meal) => preferences.matches(meal) && !matchesAllergy(meal, allergies),
  );
  final monday = mondayOf(weekOf);
  for (var dayOffset = 0; dayOffset < 7; dayOffset++) {
    final day = calendarDay(monday, dayOffset);
    if (fromDate != null && day.isBefore(calendarDay(fromDate))) continue;
    for (final (hour, category) in dailyMealSlots) {
      if (result.any(
        (entry) =>
            sameDay(entry.scheduledAt, day) &&
            isInMealSlot(entry.scheduledAt, hour),
      )) {
        continue;
      }
      final time = DateTime(day.year, day.month, day.day, hour);
      final choices = rankProfileMeals(
        eligible.where((meal) => meal.category == category),
        preferences,
        pantry: day.isBefore(calendarDay(weekOf)) ? const [] : pantry,
        date: time,
        focus: focus,
      );
      if (choices.isEmpty) continue;
      final baseId = 'auto_${day.year}_${day.month}_${day.day}_$hour';
      var id = baseId;
      var sequence = 0;
      while (result.any((entry) => entry.id == id)) {
        id = '${baseId}_${++sequence}';
      }
      result.add(
        PlannedMeal(
          id: id,
          mealId: _variedMeal(choices, result, time).id,
          scheduledAt: time,
        ),
      );
    }
  }
  return result;
}

String _ingredientKey(String name) {
  final normalized = name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  return switch (normalized) {
    'telur ayam' => 'telur',
    'bayam segar' => 'bayam',
    'tempe balok' => 'tempe',
    'beras pulen' || 'beras ramos' => 'beras',
    _ => normalized,
  };
}

double? _quantityInUnit(double amount, String from, String to) {
  final source = from.trim().toLowerCase();
  final target = to.trim().toLowerCase();
  if (source == target) return amount;
  return switch ((source, target)) {
    ('kg', 'g') || ('l', 'ml') => amount * 1000,
    ('g', 'kg') || ('ml', 'l') => amount / 1000,
    _ => null,
  };
}

/// Deducts only quantifiable recipe ingredients, using the earliest recorded
/// expiry first. The receipt stores amounts in each pantry item's own unit.
({List<PantryItem> pantry, Map<String, double> deductions}) consumeMealStock(
  Meal meal,
  double servings,
  List<PantryItem> pantry,
  DateTime date,
) {
  final remaining = List<PantryItem>.of(pantry);
  final deductions = <String, double>{};
  for (final need in recipeGroceries(meal, servings, 'consume')) {
    if (need.unit == 'porsi' || !need.quantity.isFinite || need.quantity <= 0) {
      continue;
    }
    var needed = need.quantity;
    final matching =
        remaining
            .where(
              (stock) =>
                  stock.quantity.isFinite &&
                  stock.quantity > 0 &&
                  !calendarDay(stock.expiryDate).isBefore(calendarDay(date)) &&
                  _ingredientKey(stock.name) == _ingredientKey(need.name),
            )
            .toList()
          ..sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
    for (final stock in matching) {
      if (needed <= 0) break;
      final requested = _quantityInUnit(needed, need.unit, stock.unit);
      if (requested == null) continue;
      final used = requested.clamp(0.0, stock.quantity);
      final index = remaining.indexWhere((item) => item.id == stock.id);
      remaining[index] = stock.copyWith(quantity: stock.quantity - used);
      deductions.update(
        stock.id,
        (amount) => amount + used,
        ifAbsent: () => used,
      );
      needed = (needed - _quantityInUnit(used, stock.unit, need.unit)!).clamp(
        0.0,
        needed,
      );
    }
  }
  return (pantry: remaining, deductions: deductions);
}

List<PantryItem> restoreMealStock(
  List<PantryItem> pantry,
  Map<String, double> deductions,
) => [
  for (final item in pantry)
    if (deductions.containsKey(item.id))
      item.copyWith(quantity: item.quantity + deductions[item.id]!)
    else
      item,
];

/// Fraction of the recipe's listed ingredient needs covered by recorded stock.
/// This estimates each meal independently and does not reserve or consume stock.
double pantryCoverage(
  Meal meal,
  double servings,
  List<PantryItem> pantry,
  DateTime date,
) {
  final requirements = recipeGroceries(meal, servings, 'coverage');
  if (requirements.isEmpty) return 0;
  var covered = 0.0;
  for (final need in requirements) {
    var available = 0.0;
    var hasStock = false;
    var hasUnknownUnit = false;
    for (final stock in pantry) {
      if (stock.quantity <= 0 ||
          !stock.quantity.isFinite ||
          calendarDay(stock.expiryDate).isBefore(calendarDay(date)) ||
          _ingredientKey(stock.name) != _ingredientKey(need.name)) {
        continue;
      }
      hasStock = true;
      final amount = _quantityInUnit(stock.quantity, stock.unit, need.unit);
      if (amount == null) {
        hasUnknownUnit = true;
      } else {
        available += amount;
      }
    }
    if (!hasStock) continue;
    if (need.unit == 'porsi' || need.quantity <= 0) {
      covered += 1;
    } else {
      final fraction = (available / need.quantity).clamp(0.0, 1.0);
      covered += hasUnknownUnit && fraction < 0.5 ? 0.5 : fraction;
    }
  }
  return covered / requirements.length;
}

List<Nutrient> focusNutrients(NutritionFocus focus) => switch (focus) {
  NutritionFocus.general || NutritionFocus.budget => [
    Nutrient.calories,
    Nutrient.protein,
    Nutrient.carbs,
    Nutrient.fat,
    Nutrient.fiber,
    Nutrient.sugar,
  ],
  NutritionFocus.cholesterol => [
    Nutrient.saturatedFat,
    Nutrient.cholesterol,
    Nutrient.transFat,
    Nutrient.fiber,
    Nutrient.sodium,
  ],
  NutritionFocus.heart => [
    Nutrient.sodium,
    Nutrient.saturatedFat,
    Nutrient.fiber,
    Nutrient.cholesterol,
    Nutrient.potassium,
  ],
  NutritionFocus.protein => [
    Nutrient.protein,
    Nutrient.calories,
    Nutrient.carbs,
    Nutrient.fat,
    Nutrient.fiber,
  ],
};

List<GroceryItem> recipeGroceries(Meal meal, double servings, String prefix) {
  if (meal.source != MealSource.cook) return [];
  final result = <GroceryItem>[];
  final pattern = RegExp(r'^(.*?)\s+(\d+(?:[.,]\d+)?(?:/\d+)?)\s*(.*)$');
  for (var i = 0; i < meal.ingredients.length; i++) {
    final text = meal.ingredients[i];
    final match = pattern.firstMatch(text);
    final name = match?.group(1) ?? text;
    if (const ['air', 'air hangat'].contains(name.toLowerCase())) continue;
    final quantityText = match?.group(2) ?? '1';
    final parts = quantityText.split('/');
    var quantity = double.parse(parts.first.replaceAll(',', '.'));
    if (parts.length == 2) quantity /= double.parse(parts[1]);
    final unit = match?.group(3)?.trim();
    result.add(
      GroceryItem(
        id: '${prefix}_$i',
        name: name,
        quantity: quantity * servings,
        unit: unit == null || unit.isEmpty ? 'porsi' : unit,
        price: 0,
      ),
    );
  }
  return result;
}
