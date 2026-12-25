import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../budget/data/budget_controller.dart';
import '../../wallet/data/wallet_models.dart';
import '../../wallet/data/wallet_format.dart';
import '../data/transaction_models.dart';
import '../data/transaction_repository.dart';
import 'transaction_form_screen.dart';

class TransactionListScreen extends StatefulWidget {
  const TransactionListScreen({
    super.key,
    required this.repository,
    required this.wallets,
  });

  final TransactionRepository repository;
  final List<WalletModel> wallets;

  @override
  State<TransactionListScreen> createState() => _TransactionListScreenState();
}

class _TransactionListScreenState extends State<TransactionListScreen> {
  List<TransactionItemModel> _items = [];
  String? _filterType;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    _loadCategories();
  }

    // F09: pilihan filter
  DateTimeRange? _range;
  int? _walletId;
  int? _categoryId;
  List<TransactionCategoryOption> _categories = [];

  String _day(DateTime date) => date.toIso8601String().substring(0, 10);

  Map<String, String> get _filters => {
    if (_walletId != null) 'wallet_id': '$_walletId',
    if (_categoryId != null) 'category_id': '$_categoryId',
    if (_range != null) 'from': _day(_range!.start),
    if (_range != null) 'to': _day(_range!.end),
  };

  Future<void> _pickRange() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: _range,
    );
    if (range == null) return;
    _range = range;
    await _load();
  }

  Future<void> _loadCategories() async {
    try {
      final result = [
        ...await widget.repository.getCategories('pengeluaran'),
        ...await widget.repository.getCategories('pendapatan'),
      ];
      if (mounted) setState(() => _categories = result);
    } catch (_) {
      // Daftar transaksi tetap tampil walau kategori gagal dimuat
    }
  }

  Widget _filterRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wrap(
        spacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          OutlinedButton.icon(
            onPressed: _pickRange,
            icon: const Icon(Icons.date_range),
            label: Text(
              _range == null
                  ? 'Tanggal'
                  : '${_day(_range!.start)} - ${_day(_range!.end)}',
            ),
          ),
          DropdownButton<int?>(
            value: _walletId,
            items: [
              const DropdownMenuItem(value: null, child: Text('Semua dompet')),
              for (final wallet in widget.wallets)
                DropdownMenuItem(value: wallet.id, child: Text(wallet.name)),
            ],
            onChanged: (value) {
              _walletId = value;
              _load();
            },
          ),
          DropdownButton<int?>(
            value: _categoryId,
            items: [
              const DropdownMenuItem(
                value: null,
                child: Text('Semua kategori'),
              ),
              for (final category in _categories)
                DropdownMenuItem(
                  value: category.id,
                  child: Text(category.name),
                ),
            ],
            onChanged: (value) {
              _categoryId = value;
              _load();
            },
          ),
          TextButton(
            onPressed: () {
              _range = null;
              _walletId = null;
              _categoryId = null;
              _load();
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
            final data = await widget.repository.list(
        type: _filterType,
        filters: _filters,
      );
      if (!mounted) return;
      setState(() {
        _items = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

    // F09: detail transaksi
  void _showDetail(TransactionItemModel item) {
    final date = item.transactionDate;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Detail Transaksi'),
        content: Text(
          'Jenis: ${_typeLabel(item.type)}\n'
          'Nominal: ${formatRupiah(item.amount)}\n'
          'Kategori: ${item.categoryName ?? '-'}\n'
          'Dompet: ${item.walletName ?? '-'}\n'
          'Tanggal: ${date.day}/${date.month}/${date.year}\n'
          'Catatan: ${item.note ?? '-'}',
        ),
        actions: [
          if (item.hasReceipt)
            TextButton(
              onPressed: () => _showReceiptDialog(item.receiptUrl!),
              child: const Text('Struk'),
            ),
          if (item.isEditable)
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _editItem(item);
              },
              child: const Text('Ubah'),
            ),
          if (item.isEditable)
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _deleteItem(item);
              },
              child: const Text('Hapus'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }
  Future<void> _deleteItem(TransactionItemModel item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Transaksi?'),
        content: Text(
          'Hapus ${item.categoryName ?? _typeLabel(item.type)} sebesar ${_formatRp(item.amount)}? Saldo dompet akan otomatis disesuaikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD63031),
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await widget.repository.delete(item.id);
      if (!mounted) return;
      try {
        await context.read<BudgetController>().load(
          item.transactionDate.month,
          item.transactionDate.year,
        );
      } on ProviderNotFoundException {
        // Lewati jika dijalankan di widget test tanpa BudgetController
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Transaksi dihapus.')));
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _editItem(TransactionItemModel item) async {
    if (!item.isEditable) return;
    if (!widget.wallets.any((wallet) => wallet.id == item.walletId)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dompet transaksi tidak tersedia.')),
      );
      return;
    }

    final result = await Navigator.of(context).push<Object?>(
      MaterialPageRoute(
        builder: (_) => TransactionFormScreen(
          repository: widget.repository,
          wallets: widget.wallets,
          initialTransaction: item,
        ),
      ),
    );
    if (!mounted || result == null) return;

    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result == 'deleted'
              ? 'Transaksi dihapus.'
              : 'Perubahan transaksi disimpan.',
        ),
      ),
    );
  }

  void _showReceiptDialog(String receiptUrl) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              title: const Text('Foto Struk'),
              automaticallyImplyLeading: false,
              actions: [
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            Image.network(
              receiptUrl,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Gagal memuat gambar struk.'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatRp(double value) {
    final digits = value.abs().round().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      final idxFromEnd = digits.length - i;
      buffer.write(digits[i]);
      if (idxFromEnd > 1 && idxFromEnd % 3 == 1) {
        buffer.write('.');
      }
    }
        return formatRupiah(value.abs());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFFBF8F3),
      appBar: AppBar(
        backgroundColor: Color(0xFFFBF8F3),
        elevation: 0,
        title: const Text(
          'Riwayat Transaksi',
          style: TextStyle(
            color: AppPalette.darkInk,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _filterChip('Semua', null),
                _filterChip('Pengeluaran', 'pengeluaran'),
                _filterChip('Pendapatan', 'pendapatan'),
              ],
            ),
          ),
          _filterRow(),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(child: Text(_error!))
                : _items.isEmpty
                ? const Center(
                    child: Text(
                      'Belum ada riwayat transaksi.',
                      style: TextStyle(color: Color(0xFF6B7280)),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _items.length,
                      itemBuilder: (context, index) {
                        final item = _items[index];
                        final isIncome = item.isIncome;
                        final typeLabel = item.categoryName == null
                            ? _typeLabel(item.type)
                            : '${_typeLabel(item.type)} · ${item.categoryName}';
                        final transactionDate =
                            '${item.transactionDate.day}/${item.transactionDate.month}/${item.transactionDate.year}';
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: isIncome
                                      ? const Color(0xFFE6F6F0)
                                      : const Color(0xFFFDECEC),
                                  child: Icon(
                                    isIncome
                                        ? Icons.arrow_downward_rounded
                                        : Icons.arrow_upward_rounded,
                                    color: isIncome
                                        ? const Color(0xFF0B875B)
                                        : const Color(0xFFD63031),
                                  ),
                                ),
                                                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: 'Detail',
                                  icon: const Icon(Icons.info_outline),
                                  onPressed: () => _showDetail(item),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        typeLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        '${item.walletName ?? ''} · $transactionDate',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Color(0xFF6B7280),
                                          fontSize: 12,
                                        ),
                                      ),
                                      if (item.note != null &&
                                          item.note!.isNotEmpty)
                                        Text(
                                          item.note!,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Color(0xFF6B7280),
                                            fontSize: 12,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '${isIncome ? '+' : '-'}${_formatRp(item.amount)}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: isIncome
                                            ? const Color(0xFF0B875B)
                                            : const Color(0xFFD63031),
                                      ),
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (item.hasReceipt)
                                          IconButton(
                                            constraints:
                                                const BoxConstraints.tightFor(
                                                  width: 36,
                                                  height: 36,
                                                ),
                                            padding: EdgeInsets.zero,
                                            visualDensity:
                                                VisualDensity.compact,
                                            icon: const Icon(
                                              Icons.receipt_long_rounded,
                                              size: 20,
                                            ),
                                            tooltip: 'Lihat Struk',
                                            onPressed: () => _showReceiptDialog(
                                              item.receiptUrl!,
                                            ),
                                          ),
                                        if (item.isEditable)
                                          IconButton(
                                            constraints:
                                                const BoxConstraints.tightFor(
                                                  width: 36,
                                                  height: 36,
                                                ),
                                            padding: EdgeInsets.zero,
                                            visualDensity:
                                                VisualDensity.compact,
                                            icon: const Icon(
                                              Icons.edit_outlined,
                                              size: 20,
                                            ),
                                            tooltip: 'Edit',
                                            onPressed: () => _editItem(item),
                                          ),
                                        IconButton(
                                          constraints:
                                              const BoxConstraints.tightFor(
                                                width: 36,
                                                height: 36,
                                              ),
                                          padding: EdgeInsets.zero,
                                          visualDensity: VisualDensity.compact,
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            size: 20,
                                            color: Color(0xFFD63031),
                                          ),
                                          tooltip: 'Hapus',
                                          onPressed: () => _deleteItem(item),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String label, String? typeValue) {
    final selected = _filterType == typeValue;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        setState(() => _filterType = typeValue);
        _load();
      },
    );
  }

  String _typeLabel(String type) {
    return switch (type) {
      'pengeluaran' => 'Pengeluaran',
      'pendapatan' => 'Pendapatan',
      'transfer_masuk' => 'Transfer masuk',
      'transfer_keluar' => 'Transfer keluar',
      _ => type,
    };
  }
}
