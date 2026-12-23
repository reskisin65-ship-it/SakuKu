import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakuku/features/home/data/home_models.dart';
import 'package:sakuku/features/home/presentation/home_components.dart';

void main() {
  testWidgets('expense chart renders category and empty state', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExpenseCategoryChart(
            categories: [
              HomeExpenseCategory(
                categoryId: 1,
                categoryName: 'Makan',
                icon: null,
                color: '#FF0000',
                total: 800,
                percentage: 80,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Pengeluaran per kategori'), findsOneWidget);
    expect(find.text('Makan'), findsOneWidget);
    expect(find.textContaining('80%'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExpenseCategoryChart(
            categories: [
              HomeExpenseCategory(
                categoryId: 1,
                categoryName: 'Makan',
                icon: null,
                color: '#FF0000',
                total: 800,
                percentage: 80,
              ),
            ],
            hidden: true,
          ),
        ),
      ),
    );

    expect(find.text('Rp800'), findsNothing);
    expect(find.textContaining('Rp ••••••'), findsNWidgets(2));

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ExpenseCategoryChart(categories: [])),
      ),
    );

    expect(find.textContaining('Belum ada pengeluaran'), findsOneWidget);
    expect(find.text('Pengeluaran per kategori'), findsOneWidget);
  });

  testWidgets('budget progress renders status and empty state', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BudgetProgressList(
            budgets: [
              HomeBudget(
                id: 1,
                categoryName: 'Makan',
                amountLimit: 1000,
                spent: 800,
                remaining: 200,
                percentage: 80,
                status: 'peringatan',
              ),
            ],
            hidden: false,
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.text('Makan'), findsOneWidget);
    expect(find.text('Peringatan'), findsOneWidget);
    expect(find.textContaining('80%'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BudgetProgressList(
            budgets: const [],
            hidden: false,
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.textContaining('Belum ada anggaran'), findsOneWidget);
    expect(find.text('Progres anggaran'), findsOneWidget);
  });

  testWidgets('recent transactions render type visuals and empty state', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RecentTransactionsList(
            transactions: [
              HomeTransaction(
                id: 1,
                type: 'pengeluaran',
                amount: 500,
                transactionDate: '2026-12-21T10:00:00+07:00',
                note: 'Makan Siang',
                walletName: 'Tunai',
                categoryName: 'Makan',
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Makan Siang'), findsOneWidget);
    expect(find.text('Tunai · 21/12/2026'), findsOneWidget);
    expect(find.text('-Rp500'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RecentTransactionsList(
            transactions: [
              HomeTransaction(
                id: 1,
                type: 'pengeluaran',
                amount: 500,
                transactionDate: '2026-12-21T10:00:00+07:00',
                note: null,
                walletName: 'Tunai',
                categoryName: 'Makan',
              ),
            ],
            hidden: true,
          ),
        ),
      ),
    );

    expect(find.text('Rp500'), findsNothing);
    expect(find.text('Rp ••••••'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: RecentTransactionsList(transactions: [])),
      ),
    );

    expect(find.textContaining('Belum ada transaksi'), findsOneWidget);
  });
}
