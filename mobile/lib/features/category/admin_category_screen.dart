import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/finance_widgets.dart';

/// Layar Admin untuk mengelola kategori bawaan yang dipakai semua pengguna.
class AdminCategoryScreen extends StatefulWidget {
  const AdminCategoryScreen({super.key, required this.token});

  final String token;

  @override
  State<AdminCategoryScreen> createState() => _AdminCategoryScreenState();
}

class _AdminCategoryScreenState extends State<AdminCategoryScreen> {
  final _api = ApiClient();
  String _type = 'pengeluaran';
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;

  static const _icons = <String, IconData>{
    'restaurant': Icons.restaurant_rounded,
    'directions_car': Icons.directions_car_rounded,
    'shopping_bag': Icons.shopping_bag_rounded,
    'receipt': Icons.receipt_long_rounded,
    'favorite': Icons.favorite_rounded,
    'school': Icons.school_rounded,
    'sports': Icons.sports_soccer_rounded,
    'fitness': Icons.fitness_center_rounded,
    'work': Icons.work_rounded,
    'savings': Icons.savings_rounded,
    'card_giftcard': Icons.card_giftcard_rounded,
    'category': Icons.category_rounded,
  };

  static const _colors = <String>[
    '#F25C84',
    '#F5A623',
    '#237463',
    '#9085E8',
    '#5A4FCF',
    '#BA1A1A',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final type = _type;
      final response = await _api.adminCategories(widget.token, type);
      if (!mounted || type != _type) return;
      setState(() {
        _items = (response['data']['categories'] as List<dynamic>)
            .cast<Map<String, dynamic>>();
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      _showError(error);
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      await _load();
    } catch (error) {
      if (!mounted) return;
      _showError(error);
    }
  }

  void _showError(Object error) {
    final message = error is ApiException && error.fieldErrors.isNotEmpty
        ? error.fieldErrors.values.first.join()
        : '$error';
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Color _parseColor(String? hex) {
    if (hex == null || hex.length != 7) return AppPalette.lavender;
    final value = int.tryParse(hex.substring(1), radix: 16);
    return value == null ? AppPalette.lavender : Color(0xFF000000 | value);
  }

  Future<void> _form([Map<String, dynamic>? item]) async {
    var name = item?['name'] as String? ?? '';
    var icon = item?['icon'] as String? ?? 'category';
    if (!_icons.containsKey(icon)) icon = 'category';
    var color = item?['color'] as String? ?? _colors.first;
    if (!_colors.contains(color)) color = _colors.first;

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            item == null ? 'Tambah kategori bawaan' : 'Ubah kategori bawaan',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  initialValue: name,
                  autofocus: true,
                  maxLength: 50,
                  decoration: const InputDecoration(labelText: 'Nama kategori'),
                  onChanged: (value) => name = value,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Ikon',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final entry in _icons.entries)
                      ChoiceChip(
                        label: Icon(entry.value, size: 18),
                        selected: icon == entry.key,
                        onSelected: (_) =>
                            setDialogState(() => icon = entry.key),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'Warna',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  children: [
                    for (final hex in _colors)
                      GestureDetector(
                        onTap: () => setDialogState(() => color = hex),
                        child: CircleAvatar(
                          radius: 18,
                          backgroundColor: _parseColor(hex),
                          child: color == hex
                              ? const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 18,
                                )
                              : null,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, {
                'name': name.trim(),
                'icon': icon,
                'color': color,
              }),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    if (result == null || result['name']!.isEmpty) return;
    await _run(
      () => _api.saveAdminCategory(widget.token, {
        ...result,
        'type': _type,
      }, item?['id'] as int?),
    );
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hapus ${item['name']}?'),
        content: const Text(
          'Kalau kategori ini sudah dipakai transaksi atau anggaran, '
          'kategori akan diarsipkan dan tidak lagi ditawarkan ke pengguna.',
        ),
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
    await _run(() => _api.deleteAdminCategory(widget.token, item['id'] as int));
  }

  Future<void> _reactivate(Map<String, dynamic> item) async {
    await _run(
      () => _api.saveAdminCategory(widget.token, {
        'name': item['name'],
        'is_archived': false,
      }, item['id'] as int),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const FinanceAppBar(title: 'Kategori Bawaan'),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _form(),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: SegmentedButton<String>(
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
                _load();
              },
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Text(
              'Kategori ini tersedia untuk semua pengguna. '
              'Pengguna tidak bisa mengubahnya.',
              style: TextStyle(color: AppPalette.muted, fontSize: 12),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _items.isEmpty
                ? const Center(child: Text('Belum ada kategori bawaan.'))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                    itemCount: _items.length,
                    itemBuilder: (context, index) {
                      final item = _items[index];
                      final archived = item['is_archived'] == true;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: _parseColor(
                              item['color'] as String?,
                            ).withValues(alpha: 0.18),
                            child: Icon(
                              _icons[item['icon']] ?? Icons.category_rounded,
                              color: _parseColor(item['color'] as String?),
                            ),
                          ),
                          title: Text(item['name'] as String),
                          subtitle: Text(
                            archived
                                ? 'Terarsip'
                                : 'Aktif untuk semua pengguna',
                          ),
                          onTap: archived ? null : () => _form(item),
                          trailing: archived
                              ? TextButton(
                                  onPressed: () => _reactivate(item),
                                  child: const Text('Aktifkan'),
                                )
                              : IconButton(
                                  icon: const Icon(Icons.delete_outline),
                                  tooltip: 'Hapus',
                                  onPressed: () => _delete(item),
                                ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
