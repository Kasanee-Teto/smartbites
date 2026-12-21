import 'package:budget_bites/features/grocery/logic/recipe_grocery_estimates.dart';
import 'package:budget_bites/features/grocery/models/grocery_item.dart';
import 'package:budget_bites/features/meals/logic/meal_planning.dart';
import 'package:budget_bites/navigation/data/mock_data.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Pepes Tahu ingredients use catalog images and prorated prices', () {
    final recipe = mockCookMeals.firstWhere((meal) => meal.id == 'm13');
    final ingredients = recipeGroceries(recipe, 2, 'test');
    final groceries = {
      for (final ingredient in ingredients)
        ingredient.name: estimateRecipeGrocery(ingredient, mockGroceryItems),
    };
    expect(groceries, hasLength(8));
    expect(groceries['Tahu Putih']!.quantity, 300);
    expect(groceries['Tahu Putih']!.unit, 'g');
    expect(groceries['Tahu Putih']!.price, 4800);
    expect(groceries['Telur']!.quantity, 2);
    expect(groceries['Telur']!.unit, 'butir');
    expect(groceries['Telur']!.price, 2800);
    expect(
      groceries['Telur']!.imageAsset,
      'assets/images/ingredients/telur_ayam.jpg',
    );
    expect(groceries['Tomat']!.quantity, 1);
    expect(groceries['Tomat']!.price, 2000);
    expect(groceries['Bawang Merah']!.price, 720);
    expect(groceries['Garam']!.quantity, 0.5);
    expect(groceries['Garam']!.price, 30);
    expect(groceries.values.every((item) => item.price > 0), isTrue);
  });

  test(
    'all cooked recipe ingredients have a sample price and bundled image',
    () async {
      final assets = <String>{};
      for (final meal in mockCookMeals) {
        for (final ingredient in recipeGroceries(meal, 1, meal.id)) {
          final grocery = estimateRecipeGrocery(ingredient, mockGroceryItems);
          final reason = '${meal.name}: ${ingredient.name} ${ingredient.unit}';
          expect(grocery.price, greaterThan(0), reason: reason);
          expect(grocery.imageAsset, isNotEmpty, reason: reason);
          expect(grocery.quantity, ingredient.quantity, reason: reason);
          expect(grocery.unit, ingredient.unit, reason: reason);
          expect(grocery.name, ingredient.name, reason: reason);
          assets.add(grocery.imageAsset);
        }
      }
      for (final path in assets) {
        expect((await rootBundle.load(path)).lengthInBytes, greaterThan(0));
      }
    },
  );

  test('unmatched ingredients and unsupported units keep manual pricing', () {
    const ingredient = GroceryItem(
      id: 'recipe_test',
      name: 'Bahan baru',
      quantity: 2,
      unit: 'potong',
      price: 0,
    );
    expect(estimateRecipeGrocery(ingredient, mockGroceryItems), ingredient);

    final tomato = estimateRecipeGrocery(
      ingredient.copyWith(name: 'Tomat', unit: 'porsi'),
      mockGroceryItems,
    );
    expect(tomato.price, 0);
    expect(tomato.imageAsset, 'assets/images/ingredients/tomat.jpg');
  });

  test('older recipe items fill missing fields and preserve edited prices', () {
    const egg = GroceryItem(
      id: 'recipe_old',
      name: 'Telur',
      quantity: 3,
      unit: 'butir',
      price: 2500,
      isChecked: true,
    );
    final updated = estimateRecipeGrocery(egg, mockGroceryItems);
    expect(updated.price, 2500);
    expect(updated.imageAsset, 'assets/images/ingredients/telur_ayam.jpg');
    expect(updated.isChecked, isTrue);
    final missingPrice = updated.copyWith(price: 0);
    expect(estimateRecipeGrocery(missingPrice, mockGroceryItems).price, 4200);
  });
}
