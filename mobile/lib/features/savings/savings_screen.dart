import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';

class SavingsScreen extends StatefulWidget {
  const SavingsScreen({super.key, required this.token});
  final String token;
  @override
  State<SavingsScreen> createState() => _SavingsScreenState();
}

class _SavingsScreenState extends State<SavingsScreen> {
  final _api = ApiClient();
  List<dynamic>? _goals;

  @override
  void initState() {
    super.initState();
    _run(() async {});
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      final res = await _api.savingsGoals(widget.token);
      if (mounted) setState(() => _goals = res['data']['goals'] as List);
    } catch (e) {
      if (!mounted) return;
      setState(() => _goals ??= []);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));
    }
  }

  Future<String?> _ask(String label, {bool number = false}) => showDialog<String>(
        context: context,
        builder: (context) {
          var value = '';
          return AlertDialog(
            title: Text(label),
            content: TextField(
              autofocus: true,
              keyboardType: number ? TextInputType.number : TextInputType.text,
              onChanged: (v) => value = v,
            ),
            actions: [TextButton(onPressed: () => Navigator.pop(context, value.trim()), child: const Text('Lanjut'))],
          );
        },
      );

  Future<void> _add() async {
    final name = await _ask('Nama tujuan');
    if (name == null || name.isEmpty || !mounted) return;
    final amount = num.tryParse(await _ask('Nominal target (angka saja)', number: true) ?? '');
    if (amount == null || !mounted) return;
    final now = DateTime.now();
    final date = await showDatePicker(context: context, initialDate: now, firstDate: now, lastDate: DateTime(now.year + 20));
    if (date == null) return;
    await _run(() => _api.savingsPost('', {'name': name, 'target_amount': amount, 'target_date': date.toIso8601String().substring(0, 10)}, widget.token));
  }

  Future<void> _deposit(Object id) async {
    final amount = num.tryParse(await _ask('Nominal setoran (angka saja)', number: true) ?? '');
    if (amount == null) return;
    await _run(() => _api.savingsPost('/$id/deposit', {'amount': amount}, widget.token));
  }

  @override
  Widget build(BuildContext context) {
    final goals = _goals;
    return Scaffold(
      appBar: AppBar(title: const Text('Target Tabungan')),
      floatingActionButton: FloatingActionButton(onPressed: _add, child: const Icon(Icons.add)),
      body: goals == null
          ? const Center(child: CircularProgressIndicator())
          : goals.isEmpty
              ? const Center(child: Text('Belum ada target tabungan'))
              : ListView(padding: const EdgeInsets.all(16), children: [
                  for (final g in goals) _card(g as Map<String, dynamic>),
                ]),
    );
  }

  Widget _card(Map<String, dynamic> g) {
    final target = double.parse('${g['target_amount']}');
    final saved = double.parse('${g['saved_amount']}');
    final left = (target - saved).clamp(0, target);
    return Card(
      child: ListTile(
        title: Text('${g['name']}'),
        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 8),
          LinearProgressIndicator(value: (saved / target).clamp(0, 1).toDouble()),
          Text('Terkumpul ${saved.toStringAsFixed(0)} dari ${target.toStringAsFixed(0)}'),
          Text('Sisa ${left.toStringAsFixed(0)} · target ${'${g['target_date']}'.substring(0, 10)}'),
        ]),
        onTap: () => _deposit(g['id'] as Object),
        onLongPress: () async {
          if (await _ask('Hapus target? Ketik HAPUS') == 'HAPUS') {
            await _run(() async => _api.savingsPost('/${g['id']}/remove', {}, widget.token));
          }
        },
      ),
    );
  }
}
