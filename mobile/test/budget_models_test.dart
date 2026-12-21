import 'package:flutter_test/flutter_test.dart';
import 'package:sakuku/features/budget/data/budget_models.dart';

void main() {
  test('BudgetListResult maps budget fields', () {
    final result = BudgetListResult.fromJson({
      'data': {
        'budgets': [
          {
            'id': 1,
            'category_id': 2,
            'category_name': 'Makan',
            'month': 12,
            'year': 2026,
            'amount_limit': 1000,
            'spent': 800,
            'remaining': 200,
            'percentage': 80,
            'status': 'peringatan',
          },
        ],
      },
    });

    expect(result.budgets, hasLength(1));
    expect(result.budgets.first.categoryName, 'Makan');
    expect(result.budgets.first.spent, 800);
    expect(result.budgets.first.status, 'peringatan');
  });

  test('CategoryListResult maps expense categories', () {
    final result = CategoryListResult.fromJson({
      'data': {
        'categories': [
          {
            'id': 2,
            'name': 'Makan',
            'type': 'pengeluaran',
            'icon': null,
            'color': '#123456',
            'is_default': true,
          },
        ],
      },
    });

    expect(result.categories, hasLength(1));
    expect(result.categories.first.name, 'Makan');
    expect(result.categories.first.isDefault, isTrue);
  });
}
