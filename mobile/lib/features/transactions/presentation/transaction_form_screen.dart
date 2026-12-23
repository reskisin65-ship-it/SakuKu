import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/finance_widgets.dart';
import '../../budget/data/budget_controller.dart';
import '../../wallet/data/wallet_format.dart';
import '../../wallet/data/wallet_models.dart';
import '../data/transaction_models.dart';
import '../data/transaction_repository.dart';

class TransactionFormScreen extends StatefulWidget {
  const TransactionFormScreen({
    super.key,
    required this.repository,
    required this.wallets,
    this.initialTransaction,
    this.initialType = 'pengeluaran',
    this.prefilledAmount,
    this.prefilledDate,
    this.prefilledNote,
    this.prefilledReceiptPath,
  });

  final TransactionRepository repository;
  final List<WalletModel> wallets;
  final TransactionItemModel? initialTransaction;
  final String initialType;

  // Parameter opsional ini juga disiapkan untuk fitur A12 (Scan Struk OCR)
  final double? prefilledAmount;
  final DateTime? prefilledDate;
  final String? prefilledNote;
  final String? prefilledReceiptPath;

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final _imagePicker = ImagePicker();

  late String _type;
  int? _selectedWalletId;
  int? _selectedCategoryId;
  late DateTime _selectedDate;

  List<TransactionCategoryOption> _categories = [];
  bool _loadingCategories = false;
  bool _submitting = false;
  String? _errorMessage;

  String? _pickedReceiptPath;
  bool _removeExistingReceipt = false;

  bool get _isEdit => widget.initialTransaction != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.initialTransaction;
    if (existing != null) {
      _type = existing.type;
      _selectedWalletId = existing.walletId;
      _selectedCategoryId = existing.categoryId;
      _selectedDate = existing.transactionDate;
      _amountController.text = existing.amount.toStringAsFixed(0);
      _noteController.text = existing.note ?? '';
    } else {
      _type = widget.initialType;
      _selectedWalletId = widget.wallets.isNotEmpty ? widget.wallets.first.id : null;
      _selectedDate = widget.prefilledDate ?? DateTime.now();
      if (widget.prefilledAmount != null && widget.prefilledAmount! > 0) {
        _amountController.text = widget.prefilledAmount!.toStringAsFixed(0);
      }
      if (widget.prefilledNote != null) {
        _noteController.text = widget.prefilledNote!;
      }
      _pickedReceiptPath = widget.prefilledReceiptPath;
    }

    _loadCategories();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    setState(() {
      _loadingCategories = true;
      _errorMessage = null;
    });

    try {
      final items = await widget.repository.getCategories(_type);
      if (!mounted) return;
      setState(() {
        _categories = items;
        final exists = items.any((c) => c.id == _selectedCategoryId);
        if (!exists) {
          _selectedCategoryId = items.isNotEmpty ? items.first.id : null;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() => _loadingCategories = false);
      }
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _selectedDate.hour,
          _selectedDate.minute,
        );
      });
    }
  }

  Future<void> _pickReceiptImage(ImageSource source) async {
    try {
      final file = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (file == null) return;
      setState(() {
        _pickedReceiptPath = file.path;
        _removeExistingReceipt = false;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil gambar: $e')),
      );
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedWalletId == null) {
      setState(() => _errorMessage = 'Pilih dompet terlebih dahulu.');
      return;
    }
    if (_selectedCategoryId == null) {
      setState(() => _errorMessage = 'Pilih kategori terlebih dahulu.');
      return;
    }

    final cleanDigits = _amountController.text.replaceAll(RegExp(r'[^0-9.]'), '');
    final amount = double.tryParse(cleanDigits) ?? 0;
    if (amount <= 0) {
      setState(() => _errorMessage = 'Nominal transaksi harus lebih dari 0.');
      return;
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      final TransactionItemModel saved;
      if (_isEdit) {
        saved = await widget.repository.update(
          widget.initialTransaction!.id,
          type: _type,
          walletId: _selectedWalletId!,
          categoryId: _selectedCategoryId!,
          amount: amount,
          transactionDate: _selectedDate,
          note: _noteController.text,
          receiptFilePath: _pickedReceiptPath,
          removeReceipt: _removeExistingReceipt,
        );
      } else {
        saved = await widget.repository.create(
          type: _type,
          walletId: _selectedWalletId!,
          categoryId: _selectedCategoryId!,
          amount: amount,
          transactionDate: _selectedDate,
          note: _noteController.text,
          receiptFilePath: _pickedReceiptPath,
        );
      }

      if (!mounted) return;
      final budgetController = context.read<BudgetController>();
      await budgetController.load(
        saved.transactionDate.month,
        saved.transactionDate.year,
      );
      final oldDate = widget.initialTransaction?.transactionDate;
      if (oldDate != null &&
          (oldDate.month != saved.transactionDate.month ||
              oldDate.year != saved.transactionDate.year)) {
        await budgetController.load(oldDate.month, oldDate.year);
      }
      if (!mounted) return;
      Navigator.of(context).pop(saved);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _confirmDelete() async {
    final existing = widget.initialTransaction;
    if (existing == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Transaksi?'),
        content: const Text(
          'Transaksi ini akan dihapus permanen dan saldo dompet akan disesuaikan kembali.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _submitting = true);
    try {
      await widget.repository.delete(existing.id);
      if (!mounted) return;
      await context.read<BudgetController>().load(
        existing.transactionDate.month,
        existing.transactionDate.year,
      );
      if (!mounted) return;
      Navigator.of(context).pop('deleted');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorMessage = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isExpense = _type == 'pengeluaran';
    final dateText =
        '${_selectedDate.day.toString().padLeft(2, '0')}/${_selectedDate.month.toString().padLeft(2, '0')}/${_selectedDate.year}';

    return Scaffold(
      appBar: FinanceAppBar(
        title: _isEdit
            ? 'Edit Transaksi'
            : (isExpense ? 'Catat Pengeluaran' : 'Catat Pendapatan'),
        showBackButton: true,
        actions: [
          if (_isEdit)
            IconButton(
              onPressed: _submitting ? null : _confirmDelete,
              icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
              tooltip: 'Hapus Transaksi',
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Pemilih Jenis Transaksi: Pengeluaran (F07) vs Pendapatan (F06)
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'pengeluaran',
                    label: Text('Pengeluaran'),
                    icon: Icon(Icons.arrow_upward_rounded),
                  ),
                  ButtonSegment(
                    value: 'pendapatan',
                    label: Text('Pendapatan'),
                    icon: Icon(Icons.arrow_downward_rounded),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: _submitting
                    ? null
                    : (selection) {
                        final next = selection.first;
                        if (next == _type) return;
                        setState(() {
                          _type = next;
                          if (_type == 'pendapatan') {
                            _pickedReceiptPath = null;
                          }
                        });
                        _loadCategories();
                      },
              ),
              const SizedBox(height: 16),

              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(color: Colors.red.shade800),
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Input Nominal
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Nominal (Rp)',
                  prefixText: 'Rp ',
                  hintText: 'Contoh: 25000',
                ),
                validator: (val) {
                  final parsed = double.tryParse(
                        (val ?? '').replaceAll(RegExp(r'[^0-9.]'), ''),
                      ) ??
                      0;
                  if (parsed <= 0) {
                    return 'Nominal wajib lebih dari 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // Dropdown Dompet
              DropdownButtonFormField<int>(
                initialValue: _selectedWalletId,
                decoration: const InputDecoration(
                  labelText: 'Dompet',
                  prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                ),
                items: widget.wallets
                    .map(
                      (w) => DropdownMenuItem<int>(
                        value: w.id,
                        child: Text('${w.name} (${formatRupiah(w.balance)})'),
                      ),
                    )
                    .toList(),
                onChanged: _submitting
                    ? null
                    : (val) => setState(() => _selectedWalletId = val),
                validator: (val) => val == null ? 'Pilih dompet' : null,
              ),
              const SizedBox(height: 14),

              // Dropdown Kategori
              _loadingCategories
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : DropdownButtonFormField<int>(
                      initialValue: _selectedCategoryId,
                      decoration: InputDecoration(
                        labelText: isExpense
                            ? 'Kategori Pengeluaran'
                            : 'Kategori Pendapatan',
                        prefixIcon: const Icon(Icons.category_outlined),
                      ),
                      items: _categories
                          .map(
                            (c) => DropdownMenuItem<int>(
                              value: c.id,
                              child: Text(c.name),
                            ),
                          )
                          .toList(),
                      onChanged: _submitting
                          ? null
                          : (val) => setState(() => _selectedCategoryId = val),
                      validator: (val) => val == null ? 'Pilih kategori' : null,
                    ),
              const SizedBox(height: 14),

              // Pemilih Tanggal
              InkWell(
                onTap: _submitting ? null : _pickDate,
                borderRadius: BorderRadius.circular(12),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Tanggal Transaksi',
                    prefixIcon: Icon(Icons.calendar_today_outlined),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(dateText),
                      const Icon(Icons.edit_calendar_outlined, size: 18),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Input Catatan
              TextFormField(
                controller: _noteController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Catatan (Opsional)',
                  hintText: 'Contoh: Makan siang di kantin',
                  prefixIcon: Icon(Icons.notes_rounded),
                ),
              ),

              // Lampiran Foto Struk (Khusus Pengeluaran - F07)
              if (isExpense) ...[
                const SizedBox(height: 18),
                Text(
                  'Foto Struk (Opsional)',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _submitting
                            ? null
                            : () => _pickReceiptImage(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: const Text('Kamera'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _submitting
                            ? null
                            : () => _pickReceiptImage(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Galeri'),
                      ),
                    ),
                  ],
                ),
                if (_pickedReceiptPath != null) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      File(_pickedReceiptPath!),
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => setState(() => _pickedReceiptPath = null),
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text('Hapus Foto'),
                    ),
                  ),
                ] else if (_isEdit &&
                    widget.initialTransaction!.hasReceipt &&
                    !_removeExistingReceipt) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      widget.initialTransaction!.receiptUrl!,
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('Foto struk tersimpan di server.'),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () =>
                          setState(() => _removeExistingReceipt = true),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Hapus Foto Tersimpan'),
                    ),
                  ),
                ],
              ],

              const SizedBox(height: 24),
              FilledButton(
                onPressed: _submitting ? null : _submit,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  backgroundColor: AppPalette.darkInk,
                ),
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(_isEdit ? 'Simpan Perubahan' : 'Simpan Transaksi'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}