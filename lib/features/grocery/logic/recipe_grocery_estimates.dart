import 'dart:math' as math;

import 'package:budget_bites/features/grocery/models/grocery_item.dart';

const _catalogNames = {
  'beras': 'beras ramos',
  'bumbu kacang': 'bumbu pecel kacang',
  'kangkung': 'kangkung segar',
  'kayu manis bubuk': 'kayu manis batang',
  'tahu': 'tahu putih',
  'telur': 'telur ayam',
  'tempe': 'tempe balok',
};

const _recipeUnitFactors = <(String, String, String), double>{
  ('asam jawa', 'sdt', 'bungkus'): 1 / 4,
  ('bawang merah', 'siung', 'g'): 5,
  ('bawang putih', 'siung', 'g'): 3,
  ('bengkuang', 'g', 'buah'): 1 / 250,
  ('bubuk kari', 'sdt', 'bungkus'): 1 / 10,
  ('bumbu pecel kacang', 'g', 'bungkus'): 1 / 100,
  ('bumbu rawon siap pakai', 'g', 'bungkus'): 1 / 50,
  ('cabai hijau', 'buah', 'g'): 5,
  ('cabai merah', 'buah', 'g'): 5,
  ('cabai rawit hijau', 'buah', 'g'): 2,
  ('cabai rawit merah', 'buah', 'g'): 2,
  ('daun bawang', 'batang', 'ikat'): 1 / 5,
  ('daun jeruk', 'lembar', 'bungkus'): 1 / 20,
  ('daun melinjo', 'genggam', 'bungkus'): 1 / 2,
  ('daun pandan', 'lembar', 'ikat'): 1 / 5,
  ('daun pisang', 'lembar', 'bungkus'): 1 / 5,
  ('daun salam', 'lembar', 'bungkus'): 1 / 10,
  ('ebi kering', 'sdm', 'g'): 8,
  ('garam', 'sdt', 'g'): 5,
  ('gula merah', 'sdt', 'g'): 4,
  ('gula pasir', 'sdt', 'g'): 4,
  ('jahe', 'cm', 'g'): 5,
  ('kacang panjang', 'g', 'ikat'): 1 / 250,
  ('kayu manis batang', 'sdt', 'bungkus'): 1 / 10,
  ('kemangi', 'genggam', 'ikat'): 1 / 2,
  ('kencur', 'cm', 'g'): 5,
  ('ketumbar bubuk', 'sdt', 'bungkus'): 1 / 10,
  ('kulit lumpia', 'lembar', 'bungkus'): 1 / 10,
  ('kulit pangsit', 'lembar', 'bungkus'): 1 / 20,
  ('kunyit', 'cm', 'g'): 5,
  ('labu siam', 'g', 'buah'): 1 / 250,
  ('lengkuas', 'cm', 'g'): 5,
  ('merica bubuk', 'sdt', 'bungkus'): 1 / 10,
  ('mie telur', 'g', 'bungkus'): 1 / 200,
  ('nanas', 'g', 'buah'): 1 / 500,
  ('pala bubuk', 'sdt', 'bungkus'): 1 / 10,
  ('saus barbeque', 'sdm', 'g'): 15,
  ('sawi hijau', 'g', 'ikat'): 1 / 250,
  ('tahu putih', 'g', 'bungkus'): 1 / 250,
  ('tahu putih', 'kotak', 'bungkus'): 1 / 4,
  ('telur ayam', 'butir', 'kg'): 0.05,
  ('tempe balok', 'g', 'papan'): 1 / 250,
  ('tepung beras', 'sdm', 'g'): 8,
  ('tepung maizena', 'sdt', 'g'): 3,
  ('tepung roti', 'sdm', 'g'): 7,
  ('tepung tapioka', 'sdm', 'g'): 8,
  ('tepung terigu', 'sdm', 'g'): 8,
  ('wijen', 'sdt', 'g'): 3,
  ('wortel', 'buah', 'g'): 100,
};

String _normalized(String value) => value.trim().toLowerCase();

String _unit(String value) => switch (_normalized(value)) {
  'liter' => 'l',
  final unit => unit,
};

double? _unitsPerRecipeUnit(String name, String from, String to) {
  if (from == to) return 1;
  return switch ((from, to)) {
    ('g', 'kg') || ('ml', 'l') => 1 / 1000,
    ('kg', 'g') || ('l', 'ml') => 1000,
    ('sdt', 'ml') => 5,
    ('sdm', 'ml') => 15,
    ('sdt', 'l') => 5 / 1000,
    ('sdm', 'l') => 15 / 1000,
    _ => _recipeUnitFactors[(name, from, to)],
  };
}

GroceryItem estimateRecipeGrocery(
  GroceryItem ingredient,
  Iterable<GroceryItem> catalog,
) {
  if (ingredient.price > 0 && ingredient.imageAsset.isNotEmpty) {
    return ingredient;
  }
  final name = _normalized(ingredient.name);
  final catalogName = _catalogNames[name] ?? name;
  final product = catalog
      .where((item) => _normalized(item.name) == catalogName)
      .firstOrNull;
  if (product == null) return ingredient;

  final factor = _unitsPerRecipeUnit(
    catalogName,
    _unit(ingredient.unit),
    _unit(product.unit),
  );
  final estimatedPrice = factor == null || product.quantity <= 0
      ? null
      : product.price * factor * ingredient.quantity / product.quantity;
  return ingredient.copyWith(
    imageAsset: ingredient.imageAsset.isEmpty
        ? product.imageAsset
        : ingredient.imageAsset,
    price:
        ingredient.price <= 0 &&
            estimatedPrice != null &&
            estimatedPrice.isFinite &&
            estimatedPrice > 0
        ? math.max(1, estimatedPrice.round())
        : ingredient.price,
  );
}
