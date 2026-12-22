import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';

class CategoryScreen extends StatefulWidget {
  const CategoryScreen({super.key, required this.token});

  final String token;

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  final _api = ApiClient();
  String _type = 'pengeluaran';
  List<dynamic> _items = [];

  @override
  void initState() {
    super.initState();
    _run(() async {});
  }

  // Jalankan aksi, lalu muat ulang daftar kategori
  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      final type = _type;
      final response = await _api.categories(widget.token, type);
      if (!mounted || type != _type) return;
      setState(() => _items = response['data']['categories'] as List<dynamic>);
    } catch (error) {
      if (!mounted) return;
      final message = error is ApiException && error.fieldErrors.isNotEmpty
          ? error.fieldErrors.values.first.join()
          : '$error';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  // Dialog tambah atau ubah
  Future<void> _form([Map<String, dynamic>? item]) async {
    var name = item?['name'] as String? ?? '';
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(item == null ? 'Tambah kategori' : 'Ubah kategori'),
        content: TextFormField(
          initialValue: name,
          autofocus: true,
          maxLength: 50,
          decoration: const InputDecoration(labelText: 'Nama kategori'),
          onChanged: (value) => name = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, name.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (result == null) return;
    await _run(
      () => _api.saveCategory(widget.token, {
        'name': result,
        'type': _type,
      }, item?['id'] as int?),
    );
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hapus ${item['name']}?'),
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
    if (ok != true) return;
    await _run(() => _api.deleteCategory(widget.token, item['id'] as int));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kategori')),
      floatingActionButton: FloatingActionButton(
        onPressed: _form,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'pengeluaran', label: Text('Pengeluaran')),
              ButtonSegment(value: 'pendapatan', label: Text('Pendapatan')),
            ],
            selected: {_type},
            onSelectionChanged: (value) {
              setState(() {
                _type = value.first;
                _items = [];
              });
              _run(() async {});
            },
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 80),
              children: [
                for (final item in _items.cast<Map<String, dynamic>>())
                  ListTile(
                    title: Text(item['name'] as String),
                    subtitle: Text(
                      item['is_default'] == true ? 'Bawaan' : 'Pribadi',
                    ),
                    onTap: item['is_default'] == true
                        ? null
                        : () => _form(item),
                    trailing: item['is_default'] == true
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _delete(item),
                          ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}