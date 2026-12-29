import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';

class TagScreen extends StatelessWidget {
  const TagScreen({super.key, required this.token});
  final String token;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Tag Transaksi')),
        body: FutureBuilder<Map<String, dynamic>>(
          future: ApiClient().tagsGet('/tags', token),
          builder: (context, snap) {
            if (snap.hasError) return Center(child: Text('Gagal: ${snap.error}'));
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final tags = <String, List<dynamic>>{};
            for (final row in snap.data!['data']['rows'] as List) {
              tags.putIfAbsent('${row['name']}', () => []).add(row);
            }
            if (tags.isEmpty) return const Center(child: Text('Belum ada transaksi bertag'));
            return ListView(children: [
              for (final tag in tags.entries)
                ExpansionTile(
                  title: Text('#${tag.key}'),
                  subtitle: Text('Keluar ${_total(tag.value, 'pengeluaran')} · Masuk ${_total(tag.value, 'pendapatan')}'),
                  children: [
                    for (final r in tag.value)
                      ListTile(
                        title: Text('${r['note'] ?? r['type']}'),
                        subtitle: Text('${r['transaction_date']}'.substring(0, 10)),
                        trailing: Text('${r['type'] == 'pengeluaran' ? '-' : '+'}${double.parse('${r['amount']}').toStringAsFixed(0)}'),
                      ),
                  ],
                ),
            ]);
          },
        ),
      );

  String _total(List<dynamic> rows, String type) => rows
      .where((r) => r['type'] == type)
      .fold<double>(0, (sum, r) => sum + double.parse('${r['amount']}'))
      .toStringAsFixed(0);
}
