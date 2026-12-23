import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../budget/data/budget_controller.dart';
import '../../wallet/data/wallet_models.dart';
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
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.repository.list(type: _filterType);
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
    return 'Rp${buffer.toString()}';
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
                                const SizedBox(width: 10),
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
