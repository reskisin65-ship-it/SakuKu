import 'package:flutter/material.dart';

enum BudgetStatusVisual { safe, warning, exceeded }

BudgetStatusVisual budgetStatusVisual(String status) {
  return switch (status) {
    'peringatan' => BudgetStatusVisual.warning,
    'terlampaui' => BudgetStatusVisual.exceeded,
    _ => BudgetStatusVisual.safe,
  };
}

Color budgetStatusColor(BudgetStatusVisual status, ColorScheme scheme) {
  return switch (status) {
    BudgetStatusVisual.warning => Colors.orange,
    BudgetStatusVisual.exceeded => scheme.error,
    BudgetStatusVisual.safe => Colors.green,
  };
}
