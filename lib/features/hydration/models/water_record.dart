// Owner: Edbert | FR: FR-22, FR-23

enum DrinkCategory {
  water('Air putih', 250, 100),
  coffee('Kopi', 150, 80),
  tea('Teh', 200, 100),
  juice('Jus', 200, 100),
  latte('Latte', 250, 80),
  wine('Wine', 150, -50),
  alcohol('Alkohol', 50, -50);

  DrinkCategory(this.label, this.defaultMl, this.creditPercent);

  final String label;
  final int defaultMl;
  final int creditPercent;

  /// Illustrative drink values per 100 ml, for plain/typical preparations.
  ({double energy, double sugar, double caffeine, double protein})
  get nutrition => switch (this) {
    water => (energy: 0.0, sugar: 0.0, caffeine: 0.0, protein: 0.0),
    coffee => (energy: 2.0, sugar: 0.0, caffeine: 40.0, protein: 0.1),
    tea => (energy: 1.0, sugar: 0.0, caffeine: 20.0, protein: 0.0),
    juice => (energy: 45.0, sugar: 9.0, caffeine: 0.0, protein: 0.5),
    latte => (energy: 55.0, sugar: 4.5, caffeine: 25.0, protein: 3.0),
    wine => (energy: 85.0, sugar: 1.0, caffeine: 0.0, protein: 0.0),
    alcohol => (energy: 230.0, sugar: 0.0, caffeine: 0.0, protein: 0.0),
  };
}

class WaterRecord {
  const WaterRecord({
    required this.id,
    required this.amountMl,
    required this.time,
    this.category = DrinkCategory.water,
  });
  final String id;
  final int amountMl;
  final DateTime time;
  final DrinkCategory category;

  double get hydrationMl => amountMl * category.creditPercent / 100;
  double get energyKcal => amountMl * category.nutrition.energy / 100;
  double get sugarGrams => amountMl * category.nutrition.sugar / 100;
  double get caffeineMg => amountMl * category.nutrition.caffeine / 100;
  double get proteinGrams => amountMl * category.nutrition.protein / 100;
}
