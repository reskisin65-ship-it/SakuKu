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
          appBar: AppBar(
            title: const Text('Anggaran'),
            actions: [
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
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            initialValue: _month,
                            decoration: const InputDecoration(
                              labelText: 'Bulan',
                            ),
                            items: List.generate(
                              12,
                              (index) => DropdownMenuItem(
                                value: index + 1,
                                child: Text(_monthName(index + 1)),
                              ),
                            ),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _month = value);
                                controller.load(_month, _year);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            initialValue: _year,
                            decoration: const InputDecoration(
                              labelText: 'Tahun',
                            ),
                            items: List.generate(
                              11,
                              (index) => DropdownMenuItem(
                                value: DateTime.now().year - 5 + index,
                                child: Text(
                                  '${DateTime.now().year - 5 + index}',
                                ),
                              ),
                            ),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _year = value);
                                controller.load(_month, _year);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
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
    final color = budgetStatusColor(visual, Theme.of(context).colorScheme);
    final icon = financeCategoryIcon(budget.categoryName);
    final badgeColor = switch (visual) {
      BudgetStatusVisual.safe => AppPalette.mint,
      BudgetStatusVisual.warning => AppPalette.peach,
      BudgetStatusVisual.exceeded => AppPalette.rose,
    };
    final badgeInk = switch (visual) {
      BudgetStatusVisual.safe => AppPalette.mintInk,
      BudgetStatusVisual.warning => AppPalette.peachInk,
      BudgetStatusVisual.exceeded => AppPalette.roseInk,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                FinanceIconBadge(
                  icon: icon,
                  backgroundColor: badgeColor,
                  foregroundColor: badgeInk,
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
            SegmentedProgressBar(
              value: budget.percentage.clamp(0, 100) / 100,
              color: color,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${budget.percentage.toStringAsFixed(0)}% terpakai',
                    style: TextStyle(color: color, fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  hidden
                      ? 'Sisa $hiddenBalance'
                      : 'Sisa ${formatRupiah(budget.remaining)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppPalette.ink,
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
