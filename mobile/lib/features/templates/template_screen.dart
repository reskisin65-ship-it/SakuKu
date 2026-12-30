import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../transactions/data/transaction_repository.dart';
import '../wallet/data/wallet_format.dart';
import '../wallet/data/wallet_models.dart';

class TemplateScreen extends StatefulWidget {
  const TemplateScreen({super.key, required this.token});

  final String token;

  @override
  State<TemplateScreen> createState() => _TemplateScreenState();
}

class _TemplateScreenState extends State<TemplateScreen> {
  final _api = ApiClient();
  late final _transactions = TransactionRepository(
    apiClient: _api,
    sessionTokenProvider: () => widget.token,
  );
  List<dynamic> _items = [];

  @override
  void initState() {
    super.initState();
    _run(() async {});
  }

  // Jalankan aksi, lalu muat ulang daftar
  Future<void> _run(Future<void> Function() action, [String? success]) async {
    try {
      await action();
      final response = await _api.templates(widget.token);
      if (!mounted) return;
      setState(() => _items = response['data']['templates'] as List<dynamic>);
      if (success != null) _show(success);
    } catch (error) {
      _show('$error');
    }
  }

  void _show(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _add() async {
    try {
      final wallets = WalletListResult.fromJson(
        await _api.wallets(widget.token),
      ).wallets;
      var type = 'pengeluaran';
      var categories = await _transactions.getCategories(type);
      if (!mounted) return;
      if (wallets.isEmpty) return _show('Buat dompet dulu.');

      var name = '';
      var amount = '';
      var walletId = wallets.first.id;
      int? categoryId;

      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, setDialog) => AlertDialog(
            title: const Text('Template baru'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    maxLength: 50,
                    decoration: const InputDecoration(labelText: 'Nama'),
                    onChanged: (v) => name = v,
                  ),
                  DropdownButton<String>(
                    isExpanded: true,
                    value: type,
                    items: const [
                      DropdownMenuItem(
                        value: 'pengeluaran',
                        child: Text('Pengeluaran'),
                      ),
                      DropdownMenuItem(
                        value: 'pendapatan',
                        child: Text('Pendapatan'),
                      ),
                    ],
                    onChanged: (v) async {
                      final result = await _transactions.getCategories(v!);
                      if (!context.mounted) return;
                      setDialog(() {
                        type = v;
                        categories = result;
                        categoryId = null;
                      });
                    },
                  ),
                  DropdownButton<int>(
                    isExpanded: true,
                    value: walletId,
                    items: [
                      for (final w in wallets)
                        DropdownMenuItem(value: w.id, child: Text(w.name)),
                    ],
                    onChanged: (v) => setDialog(() => walletId = v!),
                  ),
                  DropdownButton<int>(
                    isExpanded: true,
                    hint: const Text('Pilih kategori'),
                    value: categoryId,
                    items: [
                      for (final c in categories)
                        DropdownMenuItem(value: c.id, child: Text(c.name)),
                    ],
                    onChanged: (v) => setDialog(() => categoryId = v),
                  ),
                  TextField(
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Nominal'),
                    onChanged: (v) => amount = v,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Simpan'),
              ),
            ],
          ),
        ),
      );
      if (ok != true) return;
      if (name.trim().isEmpty ||
          categoryId == null ||
          (double.tryParse(amount) ?? 0) <= 0) {
        return _show('Nama, kategori, dan nominal wajib diisi.');
      }
      await _run(
        () => _api.createTemplate(widget.token, {
          'name': name.trim(),
          'type': type,
          'wallet_id': walletId,
          'category_id': categoryId,
          'amount': double.parse(amount),
        }),
        'Template disimpan.',
      );
    } catch (error) {
      _show('$error');
    }
  }

  // Pakai template: cukup periksa nominal dan tanggal
  Future<void> _use(Map<String, dynamic> item) async {
    var amount = double.parse('${item['amount']}').round().toString();
    var date = DateTime.now();

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: Text(item['name'] as String),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: amount,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Nominal'),
                onChanged: (v) => amount = v,
              ),
              TextButton.icon(
                icon: const Icon(Icons.date_range),
                label: Text('${date.day}/${date.month}/${date.year}'),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: date,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) setDialog(() => date = picked);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Catat'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final value = double.tryParse(amount) ?? 0;
    if (value <= 0) return _show('Nominal harus lebih dari 0.');
    await _run(
      () => _transactions.create(
        type: item['type'] as String,
        walletId: item['wallet_id'] as int,
        categoryId: item['category_id'] as int,
        amount: value,
        transactionDate: date,
      ),
      'Transaksi dicatat.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Template Favorit')),
      floatingActionButton: FloatingActionButton(
        onPressed: _add,
        child: const Icon(Icons.add),
      ),
      body: _items.isEmpty
          ? const Center(child: Text('Belum ada template.'))
          : ListView(
              children: [
                for (final item in _items.cast<Map<String, dynamic>>())
                  ListTile(
                    title: Text(item['name'] as String),
                    subtitle: Text(
                      '${item['type']} · '
                      '${formatRupiah(double.parse('${item['amount']}'))}',
                    ),
                    onTap: () => _use(item),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _run(
                        () => _api.deleteTemplate(
                          widget.token,
                          item['id'] as int,
                        ),
                        'Template dihapus.',
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}