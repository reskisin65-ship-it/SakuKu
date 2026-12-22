import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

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
    BudgetStatusVisual.warning => AppPalette.peachInk,
    BudgetStatusVisual.exceeded => scheme.error,
    BudgetStatusVisual.safe => AppPalette.mintInk,
  };
}
