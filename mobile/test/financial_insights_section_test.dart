import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakuku/core/theme/app_theme.dart';
import 'package:sakuku/features/analytics/data/financial_insights_models.dart';
import 'package:sakuku/features/analytics/presentation/financial_insights_section.dart';
import 'package:sakuku/features/wallet/data/wallet_format.dart';

void main() {
  testWidgets('renders six populated financial insights', (tester) async {
    activeCurrency = 'IDR';
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            child: FinancialInsightsSection(
              data: _sampleInsights(),
              loading: false,
              error: null,
              hidden: false,
              onRetry: () {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('Wawasan Keuangan'), findsOneWidget);
    expect(find.text('Kategori pengeluaran terbesar'), findsOneWidget);
    expect(find.text('Perbandingan dengan bulan lalu'), findsOneWidget);
    expect(find.text('Rata-rata pengeluaran harian'), findsOneWidget);
    expect(
      find.text('Perkiraan pengeluaran sampai akhir bulan'),
      findsOneWidget,
    );
    expect(find.text('Sisa aman per hari'), findsOneWidget);
    expect(find.text('Hari dengan pengeluaran terbesar'), findsOneWidget);
    expect(find.textContaining('Makan · Rp150.000 · 75.0%'), findsOneWidget);
    expect(find.textContaining('Naik Rp50.000 (25.0%)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows an explicit empty state without misleading zero values', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: FinancialInsightsSection(
            data: _sampleInsights(hasExpenses: false),
            loading: false,
            error: null,
            hidden: false,
            onRetry: () {},
          ),
        ),
      ),
    );

    expect(
      find.text('Belum ada pengeluaran pada periode ini.'),
      findsOneWidget,
    );
    expect(find.textContaining('Rp0'), findsNothing);
  });

  testWidgets('hides insight amounts when balance visibility is off', (
    tester,
  ) async {
    activeCurrency = 'IDR';
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            child: FinancialInsightsSection(
              data: _sampleInsights(),
              loading: false,
              error: null,
              hidden: true,
              onRetry: () {},
            ),
          ),
        ),
      ),
    );

    expect(find.textContaining('Rp150.000'), findsNothing);
    expect(find.textContaining('Rp ••••••'), findsWidgets);
  });

  testWidgets('uses the currency selected in the user profile', (tester) async {
    final previousCurrency = activeCurrency;
    addTearDown(() => activeCurrency = previousCurrency);
    activeCurrency = 'USD';

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            child: FinancialInsightsSection(
              data: _sampleInsights(),
              loading: false,
              error: null,
              hidden: false,
              onRetry: () {},
            ),
          ),
        ),
      ),
    );

    expect(find.textContaining(r'$ 150.000'), findsOneWidget);
  });
}

FinancialInsightsData _sampleInsights({bool hasExpenses = true}) {
  return FinancialInsightsData.fromJson({
    'period': {'month': 12, 'year': 2026},
    'has_expenses': hasExpenses,
    'insights': {
      'largest_category': {
        'available': hasExpenses,
        'reason': hasExpenses ? null : 'no_expenses',
        'category_name': hasExpenses ? 'Makan' : null,
        'amount': hasExpenses ? 150000 : null,
        'percentage': hasExpenses ? 75 : null,
      },
      'month_comparison': {
        'available': hasExpenses,
        'reason': hasExpenses ? null : 'no_expenses',
        'current_amount': hasExpenses ? 250000 : null,
        'previous_amount': hasExpenses ? 200000 : null,
        'difference': hasExpenses ? 50000 : null,
        'percentage_change': hasExpenses ? 25 : null,
        'trend': hasExpenses ? 'up' : null,
      },
      'daily_average': {
        'available': hasExpenses,
        'reason': hasExpenses ? null : 'no_expenses',
        'amount': hasExpenses ? 12500 : null,
        'elapsed_days': 12,
      },
      'month_end_forecast': {
        'available': hasExpenses,
        'reason': hasExpenses ? null : 'no_expenses',
        'amount': hasExpenses ? 387500 : null,
        'days_in_month': 31,
      },
      'safe_daily_spending': {
        'available': false,
        'reason': 'no_budget',
        'amount': null,
        'remaining_budget': null,
        'days_remaining': null,
      },
      'highest_expense_day': {
        'available': hasExpenses,
        'reason': hasExpenses ? null : 'no_expenses',
        'date': hasExpenses ? '2026-12-08' : null,
        'amount': hasExpenses ? 50000 : null,
      },
    },
  });
}
