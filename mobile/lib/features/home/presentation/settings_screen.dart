import '../../savings/savings_screen.dart';
import '../../savings/tag_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/finance_widgets.dart';
import '../../../core/config/api_config.dart';
import '../../auth/data/auth_controller.dart';
import '../../admin/admin_users_screen.dart';
import '../../category/admin_category_screen.dart';
import '../../debts/presentation/debt_list_screen.dart';
import '../../reports/export_report_screen.dart';
import '../../shortcuts/presentation/widget_shortcut_settings_screen.dart';
import '../../category/category_screen.dart';
import '../../notifications/presentation/daily_reminder_settings.dart';
import '../../notifications/presentation/notification_listener_settings.dart';
import '../../profile/profile_screen.dart';
import '../../templates/template_screen.dart';
import '../../calendar/calendar_screen.dart';
import '../../security/presentation/security_settings.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthController>(
      builder: (context, auth, _) {
        return Scaffold(
          appBar: const FinanceAppBar(title: 'Pengaturan'),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => ProfileScreen(auth: auth),
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppPalette.lavender,
                    borderRadius: BorderRadius.circular(AppRadius.extraLarge),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: AppPalette.darkInk,
                        foregroundColor: Colors.white,
                        foregroundImage: auth.user?.photoUrl == null
                            ? null
                            : NetworkImage(
                                Uri.parse(ApiConfig.baseUrl)
                                    .resolve(
                                      auth.user!.photoUrl!.startsWith('http')
                                          ? auth.user!.photoUrl!
                                          : '/${auth.user!.photoUrl}',
                                    )
                                    .toString(),
                              ),
                        child: Text(
                          _initials(auth.user?.name),
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              auth.user?.name ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(color: AppPalette.ink),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              auth.user?.email ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppPalette.ink),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppPalette.darkInk,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                auth.user?.role == 'admin'
                                    ? 'Admin'
                                    : 'Pengguna',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: AppPalette.ink),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const FinanceSectionHeading(title: 'Keuangan'),
              const SizedBox(height: 10),
                                        _SettingsMenuTile(
                icon: Icons.calendar_month,
                iconBackground: AppPalette.mint,
                iconColor: AppPalette.mintInk,
                title: 'Kalender keuangan',
                subtitle: 'Ringkasan pemasukan dan pengeluaran per tanggal',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => CalendarScreen(token: auth.sessionToken!),
                  ),
                ),
              ),
              const SizedBox(height: 10),
                            _SettingsMenuTile(
                icon: Icons.bookmark_outline,
                iconBackground: AppPalette.mint,
                iconColor: AppPalette.mintInk,
                title: 'Template favorit',
                subtitle: 'Catat transaksi berulang dengan cepat',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => TemplateScreen(token: auth.sessionToken!),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _SettingsMenuTile(
                icon: Icons.category_outlined,
                iconBackground: AppPalette.mint,
                iconColor: AppPalette.mintInk,
                title: 'Kategori pribadi',
                subtitle: 'Kategori buatanmu sendiri untuk transaksi',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => CategoryScreen(token: auth.sessionToken!),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _SettingsMenuTile(
                icon: Icons.download_outlined,
                iconBackground: AppPalette.peach,
                iconColor: AppPalette.peachInk,
                title: 'Ekspor laporan',
                subtitle: 'Unduh laporan bulanan/tahunan ke PDF atau CSV',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        ExportReportScreen(token: auth.sessionToken!),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _SettingsMenuTile(
                icon: Icons.sell_outlined,
                iconBackground: AppPalette.blue,
                iconColor: AppPalette.blueInk,
                title: 'Tag transaksi',
                subtitle: 'Total pengeluaran dan pemasukan per tag',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => TagScreen(token: auth.sessionToken!),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _SettingsMenuTile(
                icon: Icons.savings_outlined,
                iconBackground: AppPalette.peach,
                iconColor: AppPalette.peachInk,
                title: 'Target tabungan',
                subtitle: 'Buat tujuan, catat setoran, pantau progres',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => SavingsScreen(token: auth.sessionToken!),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _SettingsMenuTile(
                icon: Icons.handshake_outlined,
                iconBackground: AppPalette.blue,
                iconColor: AppPalette.blueInk,
                title: 'Catatan utang & piutang',
                subtitle: 'Pantau pinjaman, tagihan, jatuh tempo, dan cicilan',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => DebtListScreen(token: auth.sessionToken!),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _SettingsMenuTile(
                icon: Icons.widgets_outlined,
                iconBackground: AppPalette.peach,
                iconColor: AppPalette.peachInk,
                title: 'Widget & jalan pintas',
                subtitle: 'Ringkasan saldo di layar utama dan pintasan catat transaksi',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const WidgetShortcutSettingsScreen(),
                  ),
                ),
              ),
              if (auth.user?.role == 'admin') ...[
                const SizedBox(height: 22),
                const FinanceSectionHeading(title: 'Admin'),
                const SizedBox(height: 10),
                _SettingsMenuTile(
                  icon: Icons.admin_panel_settings_outlined,
                  iconBackground: AppPalette.lavender,
                  iconColor: Colors.white,
                  title: 'Kategori bawaan',
                  subtitle: 'Kategori yang tersedia untuk semua pengguna',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          AdminCategoryScreen(token: auth.sessionToken!),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                _SettingsMenuTile(
                  icon: Icons.people_outline,
                  iconBackground: AppPalette.pink,
                  iconColor: AppPalette.roseInk,
                  title: 'Pengguna & statistik',
                  subtitle: 'Lihat pengguna, nonaktifkan akun, dan statistik aplikasi',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => AdminUsersScreen(
                        token: auth.sessionToken!,
                        currentUserId: auth.user!.id,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 22),
              const FinanceSectionHeading(title: 'Pengingat & keamanan'),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [
                      DailyReminderSettings(
                        enabled: auth.user?.dailyReminderTime != null,
                        time: auth.user?.dailyReminderTime ?? '20:00',
                        saving: auth.reminderSaving,
                        error: auth.reminderError,
                        onEnabledChanged: (enabled) =>
                            auth.updateDailyReminderTime(
                              enabled
                                  ? auth.user?.dailyReminderTime ?? '20:00'
                                  : null,
                            ),
                        onTimeChanged: (time) => auth.updateDailyReminderTime(
                          dailyReminderTimeForApi(time),
                        ),
                      ),
                      const Divider(indent: 16, endIndent: 16),
                      SecuritySettings(auth: auth),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const FinanceSectionHeading(title: 'Pencatatan otomatis'),
              const SizedBox(height: 10),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: NotificationListenerSettings(),
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: auth.loading ? null : () => auth.logout(),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Keluar Akun'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppPalette.roseInk,
                  backgroundColor: AppPalette.rose,
                  side: BorderSide.none,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _initials(String? name) {
    final parts = (name ?? '').trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) {
      return 'S';
    }
    return parts.take(2).map((part) => part[0].toUpperCase()).join();
  }
}

/// Baris menu Pengaturan dengan lencana ikon berwarna agar seragam.
class _SettingsMenuTile extends StatelessWidget {
  const _SettingsMenuTile({
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: iconBackground,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: iconColor, size: 22),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
