import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/finance_widgets.dart';
import '../../budget/data/budget_status.dart';
import '../../wallet/data/wallet_format.dart';
import '../data/home_models.dart';

class BalanceCard extends StatelessWidget {
  const BalanceCard({
    super.key,
    required this.balance,
    required this.hidden,
    required this.onToggle,
    required this.walletCount,
  });

  final double balance;
  final bool hidden;
  final VoidCallback onToggle;
  final int walletCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppPalette.pinkBlock,
        borderRadius: BorderRadius.circular(AppRadius.extraLarge),
        boxShadow: [
          BoxShadow(
            color: AppPalette.pinkBlock.withValues(alpha: 0.16),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const FinanceIconBadge(
                icon: Icons.account_balance_wallet_rounded,
                backgroundColor: AppPalette.darkInk,
                foregroundColor: Colors.white,
                size: 36,
                iconSize: 20,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Total Saldo Aktif',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: AppPalette.ink),
                ),
              ),
              IconButton(
                tooltip: hidden ? 'Tampilkan saldo' : 'Sembunyikan saldo',
                onPressed: onToggle,
                color: AppPalette.ink,
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                  minimumSize: const Size(40, 40),
                  padding: EdgeInsets.zero,
                ),
                icon: Icon(hidden ? Icons.visibility_off : Icons.visibility),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            hidden ? hiddenBalance : formatRupiah(balance),
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
              fontSize: 32,
              height: 36 / 32,
              letterSpacing: -0.5,
              color: AppPalette.ink,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$walletCount Dompet Terhubung',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppPalette.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Spacer(),
            ],
          ),
        ],
      ),
    );
  }
}

class ExpenseCategoryChart extends StatelessWidget {
  const ExpenseCategoryChart({
    super.key,
    required this.categories,
    this.hidden = false,
  });

  final List<HomeExpenseCategory> categories;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FinanceSectionHeading(title: 'Pengeluaran per kategori'),
          const SizedBox(height: 10),
          const Card(
            child: FinanceEmptyState(
              icon: Icons.pie_chart_outline_rounded,
              title: 'Belum ada pengeluaran pada periode ini.',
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
        const FinanceSectionHeading(title: 'Pengeluaran per kategori'),
        const SizedBox(height: 10),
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
                            hidden ? hiddenBalance : formatRupiah(total),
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
                        FinanceIconBadge(
                          icon: financeCategoryIcon(category.categoryName),
                          backgroundColor: colors[index].withValues(
                            alpha: 0.15,
                          ),
                          foregroundColor: colors[index],
                          size: 34,
                          iconSize: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(category.categoryName)),
                        Text(
                          '${hidden ? hiddenBalance : formatRupiah(category.total)} '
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
          const FinanceSectionHeading(title: 'Progres anggaran'),
          const SizedBox(height: 10),
          const Card(
            child: FinanceEmptyState(
              icon: Icons.savings_outlined,
              title: 'Belum ada anggaran pada periode ini.',
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FinanceSectionHeading(title: 'Progres anggaran'),
        const SizedBox(height: 10),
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
                        Row(
                          children: [
                            FinanceIconBadge(
                              icon: financeCategoryIcon(budget.categoryName),
                              backgroundColor: color.withValues(alpha: 0.12),
                              foregroundColor: color,
                              size: 36,
                              iconSize: 19,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                budget.categoryName,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SegmentedProgressBar(
                          value: budget.percentage.clamp(0, 100) / 100,
                          color: color,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          hidden
                              ? '$hiddenBalance dari $hiddenBalance '
                              : '${formatRupiah(budget.spent)} dari '
                                    '${formatRupiah(budget.amountLimit)} '
                                    '(${budget.percentage.toStringAsFixed(0)}%)',
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: _BudgetStatusChip(
                            visual: status,
                            label: _budgetStatusLabel(status),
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
  const RecentTransactionsList({
    super.key,
    required this.transactions,
    this.hidden = false,
  });

  final List<HomeTransaction> transactions;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    if (transactions.isEmpty) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FinanceSectionHeading(title: 'Transaksi Terakhir'),
          SizedBox(height: 10),
          Card(
            child: FinanceEmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'Belum ada transaksi terakhir.',
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FinanceSectionHeading(
          title: 'Transaksi Terakhir',
          trailing: Text(
            'Semua',
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: AppPalette.primary),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                for (
                  var index = 0;
                  index < transactions.length && index < 3;
                  index++
                ) ...[
                  if (index > 0) ...[const Divider(height: 16)],
                  _RecentTransactionTile(
                    transaction: transactions[index],
                    hidden: hidden,
                    shortDate: _shortDate(transactions[index].transactionDate),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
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

class _RecentTransactionTile extends StatelessWidget {
  const _RecentTransactionTile({
    required this.transaction,
    required this.hidden,
    required this.shortDate,
  });

  final HomeTransaction transaction;
  final bool hidden;
  final String shortDate;

  @override
  Widget build(BuildContext context) {
    final isIncome = transaction.type == 'pendapatan';
    final isTransfer = transaction.type.startsWith('transfer_');
    final color = isIncome
        ? AppPalette.mintInk
        : isTransfer
        ? AppPalette.ink
        : AppPalette.roseInk;
    final icon = isTransfer
        ? Icons.swap_horiz
        : financeCategoryIcon(transaction.categoryName ?? transaction.type);
    final backgroundColor = isIncome
        ? AppPalette.lavender
        : isTransfer
        ? AppPalette.tealBlock
        : AppPalette.orangeBlock;
    final amountPrefix = isIncome
        ? '+'
        : isTransfer
        ? ''
        : '-';

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: FinanceIconBadge(
        icon: icon,
        backgroundColor: backgroundColor,
        foregroundColor: isTransfer ? Colors.white : AppPalette.ink,
      ),
      title: Text(
        transaction.note ??
            transaction.categoryName ??
            (isTransfer ? 'Transfer' : transaction.type),
      ),
      subtitle: Text('${transaction.walletName} · $shortDate'),
      trailing: Text(
        hidden
            ? hiddenBalance
            : '$amountPrefix${formatRupiah(transaction.amount)}',
        style: TextStyle(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _BudgetStatusChip extends StatelessWidget {
  const _BudgetStatusChip({required this.visual, required this.label});

  final BudgetStatusVisual visual;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = switch (visual) {
      BudgetStatusVisual.safe => (AppPalette.mint, AppPalette.mintInk),
      BudgetStatusVisual.warning => (AppPalette.peach, AppPalette.peachInk),
      BudgetStatusVisual.exceeded => (AppPalette.rose, AppPalette.roseInk),
    };
    return Chip(
      label: Text(label),
      backgroundColor: colors.$1,
      labelStyle: TextStyle(
        color: colors.$2,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.symmetric(horizontal: 4),
    );
  }
}

String _budgetStatusLabel(BudgetStatusVisual visual) => switch (visual) {
  BudgetStatusVisual.safe => 'Aman',
  BudgetStatusVisual.warning => 'Peringatan',
  BudgetStatusVisual.exceeded => 'Terlampaui',
};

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
