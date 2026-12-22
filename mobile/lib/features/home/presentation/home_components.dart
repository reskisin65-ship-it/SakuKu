import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../budget/data/budget_status.dart';
import '../../wallet/data/wallet_format.dart';
import '../data/home_models.dart';

class BalanceCard extends StatelessWidget {
  const BalanceCard({
    super.key,
    required this.balance,
    required this.hidden,
    required this.onToggle,
  });

  final double balance;
  final bool hidden;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Total saldo aktif'),
                  const SizedBox(height: 8),
                  Text(
                    hidden ? 'Rp ••••••' : formatRupiah(balance),
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: hidden ? 'Tampilkan saldo' : 'Sembunyikan saldo',
              onPressed: onToggle,
              icon: Icon(hidden ? Icons.visibility_off : Icons.visibility),
            ),
          ],
        ),
      ),
    );
  }
}

class ExpenseCategoryChart extends StatelessWidget {
  const ExpenseCategoryChart({super.key, required this.categories});

  final List<HomeExpenseCategory> categories;

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pengeluaran per kategori',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'Belum ada pengeluaran pada periode ini.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      );
    }

    final total = categories.fold<double>(
      0,
      (sum, category) => sum + category.total,
    );
    final colors = categories
        .map(
          (category) =>
              _parseColor(category.color) ??
              Theme.of(context).colorScheme.primary,
        )
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Pengeluaran per kategori',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                SizedBox(
                  height: 180,
                  child: CustomPaint(
                    painter: _PieChartPainter(
                      categories: categories,
                      colors: colors,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Total'),
                          Text(
                            formatRupiah(total),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ...List.generate(categories.length, (index) {
                  final category = categories[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Container(width: 12, height: 12, color: colors[index]),
                        const SizedBox(width: 8),
                        Expanded(child: Text(category.categoryName)),
                        Text(
                          '${formatRupiah(category.total)} '
                          '(${category.percentage.toStringAsFixed(0)}%)',
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Color? _parseColor(String? value) {
    if (value == null || value.isEmpty) {
      return null;
    }
    final hex = value.replaceFirst('#', '');
    if (hex.length != 6) {
      return null;
    }
    return Color(int.parse('FF$hex', radix: 16));
  }
}

class BudgetProgressList extends StatelessWidget {
  const BudgetProgressList({
    super.key,
    required this.budgets,
    required this.hidden,
    required this.onTap,
  });

  final List<HomeBudget> budgets;
  final bool hidden;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (budgets.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Progres anggaran',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'Belum ada anggaran pada periode ini.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Progres anggaran', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: budgets.take(3).map((budget) {
                final status = budgetStatusVisual(budget.status);
                final color = budgetStatusColor(
                  status,
                  Theme.of(context).colorScheme,
                );
                return InkWell(
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          budget.categoryName,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: budget.percentage.clamp(0, 100) / 100,
                          color: color,
                          backgroundColor: color.withValues(alpha: 0.2),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          hidden
                              ? '$hiddenBalance dari $hiddenBalance '
                              : '${formatRupiah(budget.spent)} dari '
                                    '${formatRupiah(budget.amountLimit)} '
                                    '(${budget.percentage.toStringAsFixed(0)}%)',
                        ),
                        Text(
                          budget.status,
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }
}

class RecentTransactionsList extends StatelessWidget {
  const RecentTransactionsList({super.key, required this.transactions});

  final List<HomeTransaction> transactions;

  @override
  Widget build(BuildContext context) {
    if (transactions.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text(
            'Belum ada transaksi terakhir.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Transaksi terakhir',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            ...transactions.take(5).map((transaction) {
              final isIncome = transaction.type == 'pendapatan';
              final isTransfer = transaction.type.startsWith('transfer_');
              final color = isIncome
                  ? Colors.green
                  : isTransfer
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.error;
              final icon = isIncome
                  ? Icons.arrow_downward
                  : isTransfer
                  ? Icons.swap_horiz
                  : Icons.arrow_upward;

              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.15),
                  foregroundColor: color,
                  child: Icon(icon),
                ),
                title: Text(
                  transaction.categoryName ??
                      (isTransfer ? 'Transfer' : transaction.type),
                ),
                subtitle: Text(
                  '${transaction.walletName} · '
                  '${_shortDate(transaction.transactionDate)}',
                ),
                trailing: Text(
                  formatRupiah(transaction.amount),
                  style: TextStyle(color: color),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  String _shortDate(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) {
      return value;
    }
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }
}

class _PieChartPainter extends CustomPainter {
  _PieChartPainter({required this.categories, required this.colors});

  final List<HomeExpenseCategory> categories;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final total = categories.fold<double>(
      0,
      (sum, category) => sum + category.total,
    );
    if (total <= 0) {
      return;
    }

    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: math.min(size.width, size.height) / 2 - 8,
    );
    var start = -math.pi / 2;
    for (var index = 0; index < categories.length; index++) {
      final sweep = categories[index].total / total * math.pi * 2;
      canvas.drawArc(rect, start, sweep, true, Paint()..color = colors[index]);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _PieChartPainter oldDelegate) {
    return oldDelegate.categories != categories || oldDelegate.colors != colors;
  }
}
