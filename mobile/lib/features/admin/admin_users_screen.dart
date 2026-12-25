import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/finance_widgets.dart';

/// Layar Admin untuk melihat statistik aplikasi dan mengelola pengguna:
/// menonaktifkan akun dan mengaktifkannya kembali.
class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({
    super.key,
    required this.token,
    required this.currentUserId,
  });

  final String token;
  final int currentUserId;

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final _api = ApiClient();
  Map<String, dynamic>? _statistics;
  List<Map<String, dynamic>> _users = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _api.adminStatistics(widget.token),
        _api.adminUsers(widget.token),
      ]);
      if (!mounted) return;
      setState(() {
        _statistics = results[0]['data'] as Map<String, dynamic>;
        _users = (results[1]['data']['users'] as List<dynamic>)
            .cast<Map<String, dynamic>>();
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      _showError(error);
    }
  }

  void _showError(Object error) {
    final message = error is ApiException ? error.message : '$error';
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggleUser(Map<String, dynamic> user, bool active) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          active
              ? 'Aktifkan akun ${user['name']}?'
              : 'Nonaktifkan akun ${user['name']}?',
        ),
        content: Text(
          active
              ? 'Pengguna bisa mengakses aplikasi lagi.'
              : 'Pengguna tidak bisa mengakses aplikasi sampai akunnya '
                    'diaktifkan kembali. Data keuangannya tidak dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(active ? 'Aktifkan' : 'Nonaktifkan'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _api.setAdminUserActive(widget.token, user['id'] as int, active);
      await _load();
    } catch (error) {
      if (!mounted) return;
      _showError(error);
    }
  }

  Widget _statCard(String label, Object? value, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppPalette.primary),
            const SizedBox(height: 8),
            Text(
              '${value ?? 0}',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            Text(label, style: const TextStyle(color: AppPalette.muted)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stats = _statistics;

    return Scaffold(
      appBar: const FinanceAppBar(title: 'Pengguna & Statistik'),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const FinanceSectionHeading(title: 'Statistik aplikasi'),
                  const SizedBox(height: 10),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.35,
                    children: [
                      _statCard(
                        'Pengguna aktif',
                        stats?['active_users'],
                        Icons.people_outline,
                      ),
                      _statCard(
                        'Total pengguna',
                        stats?['total_users'],
                        Icons.person_outline,
                      ),
                      _statCard(
                        'Total transaksi',
                        stats?['total_transactions'],
                        Icons.receipt_long_outlined,
                      ),
                      _statCard(
                        'Transaksi bulan ini',
                        stats?['transactions_this_month'],
                        Icons.calendar_month_outlined,
                      ),
                      _statCard(
                        'Pengguna baru bulan ini',
                        stats?['new_users_this_month'],
                        Icons.person_add_outlined,
                      ),
                      _statCard(
                        'Akun nonaktif',
                        stats?['inactive_users'],
                        Icons.person_off_outlined,
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  const FinanceSectionHeading(title: 'Daftar pengguna'),
                  const SizedBox(height: 4),
                  const Text(
                    'Statistik bersifat keseluruhan. Rincian keuangan tiap '
                    'pengguna tetap pribadi dan tidak ditampilkan di sini.',
                    style: TextStyle(color: AppPalette.muted, fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                  for (final user in _users)
                    Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundImage: user['photo_url'] != null
                              ? NetworkImage(user['photo_url'] as String)
                              : null,
                          child: user['photo_url'] == null
                              ? Text(
                                  (user['name'] as String).characters.first
                                      .toUpperCase(),
                                )
                              : null,
                        ),
                        title: Text(user['name'] as String),
                        subtitle: Text(
                          '${user['email']}\n'
                          '${user['role'] == 'admin' ? 'Admin' : 'Pengguna'}'
                          ' • ${user['transactions_count']} transaksi'
                          '${user['is_active'] == true ? '' : ' • Nonaktif'}',
                        ),
                        isThreeLine: true,
                        trailing: Switch(
                          value: user['is_active'] == true,
                          onChanged: user['id'] == widget.currentUserId
                              ? null
                              : (value) => _toggleUser(user, value),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}
