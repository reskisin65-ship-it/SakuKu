import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/finance_widgets.dart';
import '../../security/data/balance_visibility_controller.dart';
import '../../wallet/data/wallet_format.dart';
import '../data/budget_controller.dart';
import '../data/budget_models.dart';
import '../data/budget_status.dart';
import 'budget_form_screen.dart';

class BudgetListScreen extends StatefulWidget {
  const BudgetListScreen({super.key});

  @override
  State<BudgetListScreen> createState() => _BudgetListScreenState();
}

class _BudgetListScreenState extends State<BudgetListScreen> {
  late int _month;
  late int _year;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = now.month;
    _year = now.year;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BudgetController>().load(_month, _year);
    });
  }

  @override
  Widget build(BuildContext context) {
    final visibility = context.watch<BalanceVisibilityController>();
    return Consumer<BudgetController>(
      builder: (context, controller, _) {
        return Scaffold(
          appBar: FinanceAppBar(
            title: 'Anggaran',
            actions: [
              Container(
                margin: const EdgeInsets.only(right: 4),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppRadius.extraLarge),
                  border: Border.all(color: AppPalette.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Bulan sebelumnya',
                      visualDensity: VisualDensity.compact,
                      onPressed: controller.loading
                          ? null
                          : () => _changePeriod(controller, -1),
                      icon: const Icon(Icons.chevron_left_rounded, size: 18),
                    ),
                    Text(
                      '${_monthName(_month)} $_year',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                    IconButton(
                      tooltip: 'Bulan berikutnya',
                      visualDensity: VisualDensity.compact,
                      onPressed: controller.loading
                          ? null
                          : () => _changePeriod(controller, 1),
                      icon: const Icon(Icons.chevron_right_rounded, size: 18),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Muat ulang',
                onPressed: controller.loading
                    ? null
                    : () => controller.load(_month, _year),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: () => controller.load(_month, _year),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                if (controller.budgets.isNotEmpty)
                  _BudgetOverviewCard(
                    budgets: controller.budgets,
                    hidden: visibility.hidden,
                  ),
                if (controller.budgets.isNotEmpty) const SizedBox(height: 16),
                if (controller.loading && controller.budgets.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 80),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (controller.error != null && controller.budgets.isEmpty)
                  _ErrorState(
                    message: controller.error!,
                    onRetry: () => controller.load(_month, _year),
                  )
                else if (controller.budgets.isEmpty)
                  const Card(
                    child: FinanceEmptyState(
                      icon: Icons.savings_outlined,
                      title: 'Belum ada anggaran untuk periode ini.',
                      description:
                          'Buat batas belanja agar pengeluaran terarah.',
                    ),
                  )
                else
                  ...controller.budgets.map(
                    (budget) => _BudgetTile(
                      budget: budget,
                      hidden: visibility.hidden,
                      onEdit: () => _openEdit(context, budget),
                      onDelete: () => _delete(context, budget),
                    ),
                  ),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: controller.mutating
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          BudgetFormScreen(month: _month, year: _year),
                    ),
                  ),
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }

  void _changePeriod(BudgetController controller, int delta) {
    final period = DateTime(_year, _month + delta);
    setState(() {
      _month = period.month;
      _year = period.year;
    });
    controller.load(_month, _year);
  }

  void _openEdit(BuildContext context, BudgetModel budget) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            BudgetFormScreen(month: _month, year: _year, budget: budget),
      ),
    );
  }

  Future<void> _delete(BuildContext context, BudgetModel budget) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus anggaran?'),
        content: Text('Anggaran ${budget.categoryName} akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    final controller = context.read<BudgetController>();
    final success = await controller.delete(budget.id, _month, _year);
    if (success && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Anggaran berhasil dihapus.')),
      );
    }
  }

  String _monthName(int month) {
    const names = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return names[month - 1];
  }
}

class _BudgetOverviewCard extends StatelessWidget {
  const _BudgetOverviewCard({required this.budgets, required this.hidden});

  final List<BudgetModel> budgets;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final spent = budgets.fold<double>(0, (total, item) => total + item.spent);
    final limit = budgets.fold<double>(
      0,
      (total, item) => total + item.amountLimit,
    );
    final percentage = limit <= 0 ? 0.0 : spent / limit * 100;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppPalette.lavender,
        borderRadius: BorderRadius.circular(AppRadius.extraLarge),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total Terpakai',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  hidden ? hiddenBalance : formatRupiah(spent),
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontSize: 28,
                    height: 32 / 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'dari batas ${hidden ? hiddenBalance : formatRupiah(limit)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Container(
            width: 76,
            height: 76,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${percentage.toStringAsFixed(0)}%',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                Text('Terpakai', style: Theme.of(context).textTheme.labelSmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetTile extends StatelessWidget {
  const _BudgetTile({
    required this.budget,
    required this.hidden,
    required this.onEdit,
    required this.onDelete,
  });

  final BudgetModel budget;
  final bool hidden;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final visual = budgetStatusVisual(budget.status);
    final color = switch (visual) {
      BudgetStatusVisual.safe => AppPalette.tealBlock,
      BudgetStatusVisual.warning => AppPalette.orangeBlock,
      BudgetStatusVisual.exceeded => AppPalette.roseInk,
    };
    final icon = financeCategoryIcon(budget.categoryName);
    final badgeColor = financeCategoryColor(budget.categoryName);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                FinanceIconBadge(
                  icon: icon,
                  backgroundColor: badgeColor,
                  foregroundColor: AppPalette.ink,
                  size: 44,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        budget.categoryName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        hidden
                            ? '$hiddenBalance / $hiddenBalance'
                            : '${formatRupiah(budget.spent)} / '
                                  '${formatRupiah(budget.amountLimit)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                _BudgetStatusChip(visual: visual),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      onEdit();
                    } else {
                      onDelete();
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Ubah batas')),
                    PopupMenuItem(value: 'delete', child: Text('Hapus')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            BudgetProgressSegments(
              value: budget.percentage.clamp(0, 100) / 100,
              color: color,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${budget.percentage.toStringAsFixed(0)}%',
                    style: TextStyle(
                      color: visual == BudgetStatusVisual.exceeded
                          ? AppPalette.roseInk
                          : AppPalette.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  hidden
                      ? 'Sisa $hiddenBalance'
                      : 'Sisa ${formatRupiah(budget.remaining)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: visual == BudgetStatusVisual.warning
                        ? AppPalette.peachInk
                        : visual == BudgetStatusVisual.exceeded
                        ? AppPalette.roseInk
                        : AppPalette.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BudgetStatusChip extends StatelessWidget {
  const _BudgetStatusChip({required this.visual});

  final BudgetStatusVisual visual;

  @override
  Widget build(BuildContext context) {
    final (label, background, foreground) = switch (visual) {
      BudgetStatusVisual.safe => ('Aman', AppPalette.mint, AppPalette.mintInk),
      BudgetStatusVisual.warning => (
        'Peringatan',
        AppPalette.peach,
        AppPalette.peachInk,
      ),
      BudgetStatusVisual.exceeded => (
        'Terlampaui',
        AppPalette.rose,
        AppPalette.roseInk,
      ),
    };
    return Chip(
      label: Text(label),
      backgroundColor: background,
      labelStyle: TextStyle(
        color: foreground,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.symmetric(horizontal: 4),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: FinanceEmptyState(
        icon: Icons.cloud_off_outlined,
        title: message,
        action: FilledButton(
          onPressed: onRetry,
          child: const Text('Coba lagi'),
        ),
      ),
    );
  }
}
