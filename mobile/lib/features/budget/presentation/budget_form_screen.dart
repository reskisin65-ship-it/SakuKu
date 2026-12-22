import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/finance_widgets.dart';
import '../data/budget_controller.dart';
import '../data/budget_models.dart';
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
      appBar: AppBar(title: Text(isEdit ? 'Ubah Anggaran' : 'Tambah Anggaran')),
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
            padding: const EdgeInsets.all(20),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: FinanceIconBadge(
                          icon: Icons.savings_outlined,
                          size: 60,
                          iconSize: 30,
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (isEdit)
                        Text(
                          widget.budget!.categoryName,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge,
                        )
                      else
                        Text(
                          'Atur batas pengeluaran',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      const SizedBox(height: 18),
                      if (!isEdit)
                        DropdownButtonFormField<int>(
                          initialValue: _categoryId,
                          decoration: InputDecoration(
                            labelText: 'Kategori pengeluaran',
                            errorText: _fieldError(controller, 'category_id'),
                          ),
                          items: availableCategories
                              .map(
                                (category) => DropdownMenuItem(
                                  value: category.id,
                                  child: Text(category.name),
                                ),
                              )
                              .toList(),
                          validator: BudgetValidators.category,
                          onChanged: (value) =>
                              setState(() => _categoryId = value),
                        ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Batas anggaran',
                          errorText: _fieldError(controller, 'amount_limit'),
                        ),
                        validator: BudgetValidators.amount,
                      ),
                      const SizedBox(height: 24),
                      if (controller.error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Text(
                            controller.error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      FilledButton(
                        onPressed: controller.mutating
                            ? null
                            : () => _save(context),
                        child: controller.mutating
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(isEdit ? 'Simpan Batas' : 'Tambah Anggaran'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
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

  String? _fieldError(BudgetController controller, String field) {
    final messages = controller.fieldErrors[field];
    return messages == null || messages.isEmpty ? null : messages.first;
  }
}
