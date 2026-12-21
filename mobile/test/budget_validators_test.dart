import 'package:flutter_test/flutter_test.dart';
import 'package:sakuku/features/budget/data/budget_status.dart';
import 'package:sakuku/features/budget/data/budget_validators.dart';

void main() {
  test('budget amount must be greater than zero', () {
    expect(BudgetValidators.amount('0'), isNotNull);
    expect(BudgetValidators.amount('-1'), isNotNull);
    expect(BudgetValidators.amount('1000'), isNull);
  });

  test('budget category is required', () {
    expect(BudgetValidators.category(null), isNotNull);
    expect(BudgetValidators.category(1), isNull);
  });

  test('status mapping uses warning and exceeded states', () {
    expect(budgetStatusVisual('aman'), BudgetStatusVisual.safe);
    expect(budgetStatusVisual('peringatan'), BudgetStatusVisual.warning);
    expect(budgetStatusVisual('terlampaui'), BudgetStatusVisual.exceeded);
  });
}
