import 'package:budget_bites/features/pantry/logic/pantry_stock_values.dart';
import 'package:budget_bites/navigation/data/mock_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('combines positive stock batches and preserves unknown prices', () {
    final item = mockPantryItems.first.copyWith(quantity: 2, unitPrice: 1000);
    final second = item.copyWith(
      id: 'second',
      name: ' TELUR AYAM ',
      quantity: 3,
      unitPrice: 1500,
    );
    final depleted = item.copyWith(id: 'depleted', quantity: 0, unitPrice: 0);
    expect(pantryStockValues([item, second, depleted]), [
      (name: item.name, price: 6500),
    ]);
    expect(
      pantryStockValues([item, second.copyWith(unitPrice: 0)]).single.price,
      isNull,
    );
  });
}
