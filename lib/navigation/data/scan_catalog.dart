import 'package:budget_bites/features/grocery/models/grocery_item.dart';
import 'package:budget_bites/features/hydration/models/water_record.dart';
import 'package:budget_bites/features/meals/models/meal.dart';
import 'package:budget_bites/features/scanning/models/scan_candidate.dart';

// ML Kit's general-purpose labels are English. Exact local food selection
// remains a user decision, especially for Indonesian prepared meals.
const _ingredientKeywords = <String, List<String>>{
  'Telur Ayam': ['egg', 'eggs'],
  'Beras Ramos': ['rice'],
  'Nasi Putih': ['cooked rice', 'rice'],
  'Tahu Putih': ['tofu'],
  'Tempe Balok': ['tempeh'],
  'Pisang': ['banana'],
  'Alpukat': ['avocado'],
  'Nanas': ['pineapple'],
  'Dada Ayam': ['chicken', 'chicken breast'],
  'Paha Ayam': ['chicken'],
  'Daging Sapi': ['beef', 'meat', 'steak'],
  'Ikan Kembung': ['fish'],
  'Ikan Nila Fillet': ['fish'],
  'Udang Kupas': ['shrimp', 'prawn'],
  'Daging Kepiting': ['crab'],
  'Wortel': ['carrot'],
  'Tomat': ['tomato'],
  'Kentang': ['potato'],
  'Bawang Putih': ['garlic'],
  'Bawang Merah': ['onion', 'shallot'],
  'Bawang Bombay': ['onion'],
  'Brokoli': ['broccoli'],
  'Kembang Kol': ['cauliflower'],
  'Jagung Manis': ['corn', 'maize'],
  'Mentimun': ['cucumber'],
  'Kol': ['cabbage'],
  'Bayam': ['spinach', 'leaf vegetable'],
  'Buncis': ['green bean', 'green beans'],
  'Cabai Merah': ['chili pepper', 'pepper'],
  'Oatmeal': ['oat', 'oatmeal'],
  'Madu': ['honey'],
  'Gula Pasir': ['sugar'],
  'Garam': ['salt'],
  'Minyak Goreng': ['oil'],
  'Mie Telur': ['noodle', 'noodles'],
};

// Illustrative per-100-g values for common ingredients. Reference amounts
// below reflect the grocery catalog's own unit or approximate pack size.
const _ingredientNutrition = <String, ScanNutrition>{
  'Telur Ayam': ScanNutrition(
    referenceAmount: 2,
    energyKcal: 143,
    proteinGrams: 12.6,
    sugarGrams: .4,
    fatGrams: 9.5,
  ),
  'Beras Ramos': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 365,
    proteinGrams: 7.1,
    sugarGrams: .1,
    fatGrams: .7,
  ),
  'Nasi Putih': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 130,
    proteinGrams: 2.7,
    sugarGrams: .1,
    fatGrams: .3,
  ),
  'Tahu Putih': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 76,
    proteinGrams: 8,
    sugarGrams: .6,
    fatGrams: 4.8,
  ),
  'Tempe Balok': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 192,
    proteinGrams: 20,
    fatGrams: 11,
  ),
  'Pisang': ScanNutrition(
    referenceAmount: 1,
    energyKcal: 105,
    proteinGrams: 1.3,
    sugarGrams: 14.4,
    fatGrams: .4,
  ),
  'Dada Ayam': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 120,
    proteinGrams: 22.5,
    fatGrams: 2.6,
  ),
  'Paha Ayam': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 144,
    proteinGrams: 19,
    fatGrams: 7,
  ),
  'Daging Sapi': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 180,
    proteinGrams: 20,
    fatGrams: 11,
  ),
  'Udang Kupas': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 85,
    proteinGrams: 20,
    fatGrams: .5,
  ),
  'Ikan Nila Fillet': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 96,
    proteinGrams: 20,
    fatGrams: 1.7,
  ),
  'Wortel': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 41,
    proteinGrams: .9,
    sugarGrams: 4.7,
    fatGrams: .2,
  ),
  'Tomat': ScanNutrition(
    referenceAmount: 1,
    energyKcal: 22,
    proteinGrams: 1.1,
    sugarGrams: 3.2,
    fatGrams: .2,
  ),
  'Kentang': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 77,
    proteinGrams: 2,
    sugarGrams: .8,
    fatGrams: .1,
  ),
  'Brokoli': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 34,
    proteinGrams: 2.8,
    sugarGrams: 1.7,
    fatGrams: .4,
  ),
  'Kembang Kol': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 25,
    proteinGrams: 1.9,
    sugarGrams: 1.9,
    fatGrams: .3,
  ),
  'Buncis': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 31,
    proteinGrams: 1.8,
    sugarGrams: 3.3,
    fatGrams: .2,
  ),
  'Oatmeal': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 379,
    proteinGrams: 13.2,
    sugarGrams: 1,
    fatGrams: 6.5,
  ),
  'Gula Pasir': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 387,
    sugarGrams: 100,
  ),
  // Serving/count estimates use approximate edible weights for bunches and fruit.
  'Bayam': ScanNutrition(
    referenceAmount: 1,
    energyKcal: 23,
    proteinGrams: 2.9,
    sugarGrams: .4,
    fatGrams: .4,
  ),
  'Kangkung Segar': ScanNutrition(
    referenceAmount: 1,
    energyKcal: 19,
    proteinGrams: 2.6,
    fatGrams: .2,
  ),
  'Sawi Hijau': ScanNutrition(
    referenceAmount: 1,
    energyKcal: 27,
    proteinGrams: 2.9,
    sugarGrams: 1.3,
    fatGrams: .4,
  ),
  'Kol': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 25,
    proteinGrams: 1.3,
    sugarGrams: 3.2,
    fatGrams: .1,
  ),
  'Mentimun': ScanNutrition(
    referenceAmount: 1,
    energyKcal: 23,
    proteinGrams: 1,
    sugarGrams: 2.5,
    fatGrams: .2,
  ),
  'Jagung Manis': ScanNutrition(
    referenceAmount: 1,
    energyKcal: 77,
    proteinGrams: 3,
    sugarGrams: 5.6,
    fatGrams: 1.2,
  ),
  'Terong Ungu': ScanNutrition(
    referenceAmount: 1,
    energyKcal: 50,
    proteinGrams: 2,
    sugarGrams: 7,
    fatGrams: .4,
  ),
  'Labu Siam': ScanNutrition(
    referenceAmount: 1,
    energyKcal: 38,
    proteinGrams: 1.6,
    sugarGrams: 3.3,
    fatGrams: .3,
  ),
  'Tauge': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 30,
    proteinGrams: 3,
    sugarGrams: 4.1,
    fatGrams: .2,
  ),
  'Kacang Panjang': ScanNutrition(
    referenceAmount: 1,
    energyKcal: 94,
    proteinGrams: 5.6,
    fatGrams: .8,
  ),
  'Kemangi': ScanNutrition(
    referenceAmount: 1,
    energyKcal: 12,
    proteinGrams: 1.6,
    sugarGrams: .2,
    fatGrams: .3,
  ),
  'Alpukat': ScanNutrition(
    referenceAmount: 1,
    energyKcal: 240,
    proteinGrams: 3,
    sugarGrams: 1,
    fatGrams: 22,
  ),
  'Nanas': ScanNutrition(
    referenceAmount: 1,
    energyKcal: 250,
    proteinGrams: 2.7,
    sugarGrams: 49,
    fatGrams: .6,
  ),
  'Madu': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 426,
    proteinGrams: .4,
    sugarGrams: 115,
    fatGrams: 0,
  ),
  'Minyak Goreng': ScanNutrition(
    referenceAmount: .1,
    energyKcal: 810,
    fatGrams: 90,
  ),
  'Tepung Terigu': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 364,
    proteinGrams: 10.3,
    sugarGrams: .3,
    fatGrams: 1,
  ),
  'Tepung Beras': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 366,
    proteinGrams: 6,
    fatGrams: 1.4,
  ),
  'Santan': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 197,
    proteinGrams: 2,
    sugarGrams: 3.3,
    fatGrams: 21,
  ),
  'Kacang Tanah': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 567,
    proteinGrams: 25.8,
    sugarGrams: 4.7,
    fatGrams: 49.2,
  ),
  'Bawang Putih': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 149,
    proteinGrams: 6.4,
    sugarGrams: 1,
    fatGrams: .5,
  ),
  'Bawang Merah': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 72,
    proteinGrams: 2.5,
    sugarGrams: 7.9,
    fatGrams: .1,
  ),
  'Bawang Bombay': ScanNutrition(
    referenceAmount: 1,
    energyKcal: 44,
    proteinGrams: 1.2,
    sugarGrams: 4.6,
    fatGrams: .1,
  ),
  'Daging Kepiting': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 97,
    proteinGrams: 19,
    fatGrams: 1.5,
  ),
  'Daging Kerang Hijau': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 86,
    proteinGrams: 12,
    fatGrams: 2.2,
  ),
  'Ikan Teri': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 131,
    proteinGrams: 20.4,
    fatGrams: 4.8,
  ),
  'Ikan Kembung': ScanNutrition(
    referenceAmount: 1,
    energyKcal: 205,
    proteinGrams: 18.6,
    fatGrams: 13.9,
  ),
  'Garam': ScanNutrition(
    referenceAmount: 100,
    energyKcal: 0,
    proteinGrams: 0,
    sugarGrams: 0,
    fatGrams: 0,
  ),
};

String scanIngredientCategory(String name) {
  final value = name.toLowerCase();
  if (RegExp(
    r'\b(ayam|ikan|udang|kerang|kepiting|daging|telur|tahu|tempe|paru)\b',
  ).hasMatch(value)) {
    return 'Protein';
  }
  if (RegExp('beras|nasi|mie|tepung|oatmeal|lontong').hasMatch(value)) {
    return 'Pokok';
  }
  if (RegExp(
    'bawang|cabai|garam|gula|bumbu|kecap|saus|merica|kunyit|jahe|lengkuas|ketumbar',
  ).hasMatch(value)) {
    return 'Bumbu';
  }
  if (RegExp(
    'bayam|kangkung|sawi|kol|wortel|buncis|tomat|mentimun|kacang panjang|brokoli|kemangi|labu|tauge|terong',
  ).hasMatch(value)) {
    return 'Sayuran';
  }
  return 'Lainnya';
}

int suggestedExpiryDaysForIngredient(String name) {
  final lower = name.toLowerCase();
  if (RegExp(r'\b(ayam|ikan|udang|kerang|kepiting|daging|paru)\b')
          .hasMatch(lower) &&
      !lower.contains('telur')) {
    return 1;
  }
  if (lower.contains('nasi') || lower.contains('kaldu')) return 3;
  if (scanIngredientCategory(name) == 'Sayuran' ||
      lower.contains('tahu') ||
      lower.contains('tempe')) {
    return 2;
  }
  return 7;
}

int _checkDays(GroceryItem item) => suggestedExpiryDaysForIngredient(item.name);

List<ScanCandidate> ingredientScanCandidates(List<GroceryItem> groceries) => [
  for (final item in groceries)
    ScanCandidate(
      id: item.id,
      name: item.name,
      imageAsset: item.imageAsset,
      quantity: switch (item.name) {
        'Telur Ayam' => 1,
        'Tahu Putih' => 150,
        'Tempe Balok' || 'Beras Ramos' => 100,
        _ => item.quantity,
      },
      unit: switch (item.name) {
        'Telur Ayam' => 'butir',
        'Tahu Putih' || 'Tempe Balok' || 'Beras Ramos' => 'g',
        _ => item.unit,
      },
      keywords: [
        ...(_ingredientKeywords[item.name] ?? const <String>[]),
        if (scanIngredientCategory(item.name) == 'Sayuran') 'vegetable',
        if (const [
          'Pisang',
          'Alpukat',
          'Nanas',
          'Jeruk Nipis',
          'Kelapa Muda',
        ].contains(item.name))
          'fruit',
      ],
      nutrition: _ingredientNutrition[item.name],
      expiryDays: _checkDays(item),
    ),
];

List<ScanCandidate> mealScanCandidates(List<Meal> meals) => [
  for (final meal in meals)
    ScanCandidate(
      id: meal.id,
      name: meal.name,
      imageAsset: meal.imageAsset,
      quantity: 1,
      unit: 'porsi',
      expiryDays: 3,
      keywords: [
        if (meal.name.toLowerCase().contains('nasi')) 'rice',
        if (meal.name.toLowerCase().contains('ayam')) 'chicken',
        if (meal.name.toLowerCase().contains('telur')) 'omelette',
        if (meal.name.toLowerCase().contains('sup') ||
            meal.name.toLowerCase().contains('soto'))
          'soup',
        if (meal.name.toLowerCase().contains('mie') ||
            meal.name.toLowerCase().contains('bihun'))
          'noodles',
      ],
      nutrition: ScanNutrition(
        referenceAmount: 1,
        energyKcal: meal.calories.toDouble(),
        proteinGrams: meal.nutrition.proteinGrams,
        sugarGrams: meal.nutrition.totalSugarsGrams,
        fatGrams: meal.nutrition.totalFatGrams,
      ),
    ),
];

List<ScanCandidate> drinkScanCandidates() => [
  for (final category in DrinkCategory.values)
    ScanCandidate(
      id: 'drink_${category.name}',
      name: category.label,
      imageAsset: 'assets/images/drinks/${category.name}.jpg',
      quantity: category.defaultMl.toDouble(),
      unit: 'ml',
      expiryDays: switch (category) {
        DrinkCategory.coffee ||
        DrinkCategory.tea ||
        DrinkCategory.juice ||
        DrinkCategory.latte => 1,
        _ => null,
      },
      keywords: [
        'drink',
        'beverage',
        ...switch (category) {
          DrinkCategory.water => ['water', 'bottled water'],
          DrinkCategory.coffee => ['coffee', 'espresso'],
          DrinkCategory.tea => ['tea'],
          DrinkCategory.juice => ['juice', 'orange juice'],
          DrinkCategory.latte => ['latte', 'cappuccino', 'milk coffee'],
          DrinkCategory.wine => ['wine'],
          DrinkCategory.alcohol => ['alcohol', 'liquor', 'cocktail'],
        },
      ],
      nutrition: ScanNutrition(
        referenceAmount: 100,
        energyKcal: category.nutrition.energy,
        sugarGrams: category.nutrition.sugar,
        caffeineMg: category.nutrition.caffeine,
        proteinGrams: category.nutrition.protein,
      ),
    ),
];
