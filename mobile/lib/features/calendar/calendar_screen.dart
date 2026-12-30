import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../transactions/data/transaction_models.dart';
import '../transactions/data/transaction_repository.dart';
import '../wallet/data/wallet_format.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.token});

  final String token;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late final _repo = TransactionRepository(
    apiClient: ApiClient(),
    sessionTokenProvider: () => widget.token,
  );
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  int _day = DateTime.now().day;
  List<TransactionItemModel> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final month = _month;
    final last = DateTime(month.year, month.month + 1, 0);
    try {
      final data = await _repo.list(
        filters: {
          'from': month.toIso8601String().substring(0, 10),
          'to': last.toIso8601String().substring(0, 10),
        },
      );
      if (mounted && month == _month) setState(() => _items = data);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  void _move(int step) {
    setState(() {
      _month = DateTime(_month.year, _month.month + step);
      _day = 1;
      _items = [];
    });
    _load();
  }

  double _total(int day, String type) => _items
      .where((t) => t.transactionDate.day == day && t.type == type)
      .fold(0, (sum, t) => sum + t.amount);

  @override
  Widget build(BuildContext context) {
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final blanks = _month.weekday - 1; // Senin di kolom pertama
    final selected = _items.where((t) => t.transactionDate.day == _day);

    return Scaffold(
      appBar: AppBar(title: const Text('Kalender Keuangan')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () => _move(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              Text('${_month.month}/${_month.year}'),
              IconButton(
                onPressed: () => _move(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 0.8,
            children: [
              for (final name in ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'])
                Center(child: Text(name)),
              for (var i = 0; i < blanks; i++) const SizedBox(),
              for (var day = 1; day <= days; day++) _cell(day),
            ],
          ),
          const Divider(),
          Text('Masuk: ${formatRupiah(_total(_day, 'pendapatan'))}'),
          Text('Keluar: ${formatRupiah(_total(_day, 'pengeluaran'))}'),
          for (final t in selected)
            ListTile(
              title: Text(t.categoryName ?? t.type),
              subtitle: Text(t.walletName ?? ''),
              trailing: Text(formatRupiah(t.amount)),
            ),
        ],
      ),
    );
  }

  // Titik hijau = ada pemasukan, merah = ada pengeluaran
  Widget _cell(int day) {
    return InkWell(
      onTap: () => setState(() => _day = day),
      child: Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          border: Border.all(
            color: day == _day ? Colors.indigo : Colors.transparent,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('$day'),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_total(day, 'pendapatan') > 0)
                  const Icon(Icons.circle, size: 7, color: Colors.green),
                if (_total(day, 'pengeluaran') > 0)
                  const Icon(Icons.circle, size: 7, color: Colors.red),
              ],
            ),
          ],
        ),
      ),
    );
  }
}