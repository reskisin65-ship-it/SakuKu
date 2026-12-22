import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/finance_widgets.dart';
import '../../wallet/data/wallet_format.dart';
import '../data/budget_controller.dart';
import '../data/budget_models.dart';
import '../data/budget_status.dart';
import '../data/budget_validators.dart';

class BudgetFormScreen extends StatefulWidget {
  const BudgetFormScreen({
    super.key,
    required this.month,
    required this.year,
    this.budget,
  });

  final int month;
  final int year;
  final BudgetModel? budget;

  @override
  State<BudgetFormScreen> createState() => _BudgetFormScreenState();
}

class _BudgetFormScreenState extends State<BudgetFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  int? _categoryId;

  @override
  void initState() {
    super.initState();
    final budget = widget.budget;
    if (budget != null) {
      _amountController.text = budget.amountLimit.toStringAsFixed(0);
      _categoryId = budget.categoryId;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (budget == null) {
        context.read<BudgetController>().loadCategories();
      }
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.budget != null;
    return Scaffold(
      appBar: FinanceAppBar(
        title: isEdit ? 'Edit Anggaran' : 'Tambah Anggaran',
        showBackButton: true,
      ),
      body: Consumer<BudgetController>(
        builder: (context, controller, _) {
          final availableCategories = controller.categories
              .where(
                (category) => !controller.budgets.any(
                  (budget) => budget.categoryId == category.id,
                ),
              )
              .toList();

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (isEdit) _BudgetEditSummary(budget: widget.budget!),
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: isEdit
                          ? AppPalette.orangeBlock
                          : AppPalette.lavender,
                      borderRadius: BorderRadius.circular(AppRadius.extraLarge),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Batas Bulanan',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        TextFormField(
                          controller: _amountController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: Theme.of(context).textTheme.displaySmall
                              ?.copyWith(
                                fontSize: 32,
                                height: 36 / 32,
                                letterSpacing: -0.5,
                                color: AppPalette.ink,
                              ),
                          decoration: InputDecoration(
                            prefixText: 'Rp ',
                            prefixStyle: Theme.of(context)
                                .textTheme
                                .displaySmall
                                ?.copyWith(fontSize: 24, color: AppPalette.ink),
                            filled: false,
                            contentPadding: EdgeInsets.zero,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            errorBorder: InputBorder.none,
                            focusedErrorBorder: InputBorder.none,
                            errorText: _fieldError(controller, 'amount_limit'),
                            errorStyle: const TextStyle(
                              color: AppPalette.roseInk,
                            ),
                          ),
                          validator: BudgetValidators.amount,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text('Bulan', style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppRadius.medium),
                      border: Border.all(color: AppPalette.border),
                    ),
                    child: Row(
                      children: [
                        const FinanceIconBadge(
                          icon: Icons.calendar_month_outlined,
                          backgroundColor: AppPalette.tealBlock,
                          foregroundColor: Colors.white,
                          size: 36,
                          iconSize: 18,
                        ),
                        const SizedBox(width: 8),
                        Text('${_monthName(widget.month)} ${widget.year}'),
                      ],
                    ),
                  ),
                  if (!isEdit) ...[
                    const SizedBox(height: 20),
                    Text(
                      'Kategori',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    FormField<int>(
                      initialValue: _categoryId,
                      validator: BudgetValidators.category,
                      builder: (field) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GridView.count(
                            crossAxisCount: 3,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                            childAspectRatio: 1.25,
                            children: [
                              for (final category in availableCategories)
                                _BudgetCategoryTile(
                                  category: category,
                                  selected: _categoryId == category.id,
                                  onTap: () {
                                    setState(() => _categoryId = category.id);
                                    field.didChange(category.id);
                                  },
                                ),
                            ],
                          ),
                          if (field.errorText != null ||
                              _fieldError(controller, 'category_id') != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                field.errorText ??
                                    _fieldError(controller, 'category_id')!,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  if (controller.error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Text(
                        controller.error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: Consumer<BudgetController>(
        builder: (context, controller, _) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton.icon(
                  onPressed: controller.mutating ? null : () => _save(context),
                  icon: controller.mutating
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check_rounded),
                  label: Text(isEdit ? 'Simpan Perubahan' : 'Simpan Anggaran'),
                ),
                if (isEdit) ...[
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: controller.mutating
                        ? null
                        : () => _delete(context, controller),
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Hapus Anggaran'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppPalette.rose,
                      foregroundColor: AppPalette.roseInk,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _save(BuildContext context) async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final amount = double.parse(_amountController.text.replaceAll(',', '.'));
    final controller = context.read<BudgetController>();
    final success = widget.budget == null
        ? await controller.create(
            {
              'category_id': _categoryId,
              'month': widget.month,
              'year': widget.year,
              'amount_limit': amount,
            },
            widget.month,
            widget.year,
          )
        : await controller.update(
            widget.budget!.id,
            amount,
            widget.month,
            widget.year,
          );

    if (success && context.mounted) {
      Navigator.pop(context);
    }
  }

  Future<void> _delete(
    BuildContext context,
    BudgetController controller,
  ) async {
    final budget = widget.budget!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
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
    if (await controller.delete(budget.id, widget.month, widget.year) &&
        context.mounted) {
      Navigator.pop(context);
    }
  }

  String? _fieldError(BudgetController controller, String field) {
    final messages = controller.fieldErrors[field];
    return messages == null || messages.isEmpty ? null : messages.first;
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

class _BudgetEditSummary extends StatelessWidget {
  const _BudgetEditSummary({required this.budget});

  final BudgetModel budget;

  @override
  Widget build(BuildContext context) {
    final visual = budgetStatusVisual(budget.status);
    final (statusBackground, statusForeground, statusLabel) = switch (visual) {
      BudgetStatusVisual.safe => (AppPalette.mint, AppPalette.mintInk, 'Aman'),
      BudgetStatusVisual.warning => (
        AppPalette.peach,
        AppPalette.peachInk,
        'Peringatan',
      ),
      BudgetStatusVisual.exceeded => (
        AppPalette.rose,
        AppPalette.roseInk,
        'Terlampaui',
      ),
    };
    return Container(
      padding: const EdgeInsets.all(20),
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(AppRadius.xLarge),
        border: Border.all(color: AppPalette.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              FinanceIconBadge(
                icon: financeCategoryIcon(budget.categoryName),
                backgroundColor: financeCategoryColor(budget.categoryName),
                foregroundColor: AppPalette.ink,
                size: 44,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      budget.categoryName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'Terpakai ${formatRupiah(budget.spent)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Text(
                '${budget.percentage.toStringAsFixed(0)}%',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  color: AppPalette.tealBlock,
                  fontSize: 28,
                  height: 32 / 28,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SegmentedProgressBar(
            value: budget.percentage.clamp(0, 100) / 100,
            color: AppPalette.tealBlock,
            height: 16,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusBackground,
                  borderRadius: BorderRadius.circular(AppRadius.extraLarge),
                ),
                child: Text(
                  statusLabel,
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: statusForeground),
                ),
              ),
              const Spacer(),
              Text(
                'Sisa ${formatRupiah(budget.remaining)}',
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BudgetCategoryTile extends StatelessWidget {
  const _BudgetCategoryTile({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final CategoryModel category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = _categoryColor(category);
    return Material(
      color: selected ? AppPalette.darkInk : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xLarge),
        side: BorderSide(
          color: selected ? AppPalette.darkInk : AppPalette.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FinanceIconBadge(
              icon: financeCategoryIcon(category.name),
              backgroundColor: color,
              foregroundColor: AppPalette.ink,
              size: 40,
              iconSize: 20,
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                category.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: selected ? Colors.white : AppPalette.ink),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _categoryColor(CategoryModel category) {
    final value = category.color?.replaceFirst('#', '');
    final parsed = value != null && value.length == 6
        ? int.tryParse(value, radix: 16)
        : null;
    return parsed == null
        ? financeCategoryColor(category.name)
        : Color(0xFF000000 | parsed);
  }
}
