import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/finance_widgets.dart';
import '../../../core/config/api_config.dart';
import '../../auth/data/auth_controller.dart';
import '../../admin/admin_users_screen.dart';
import '../../category/admin_category_screen.dart';
import '../../reports/export_report_screen.dart';
import '../../category/category_screen.dart';
import '../../notifications/presentation/daily_reminder_settings.dart';
import '../../notifications/presentation/notification_listener_settings.dart';
import '../../profile/profile_screen.dart';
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
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: AppPalette.ink),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.category_outlined),
                  title: const Text('Kategori pribadi'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => CategoryScreen(token: auth.sessionToken!),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.download_outlined),
                  title: const Text('Ekspor laporan'),
                  subtitle: const Text(
                    'Unduh laporan bulanan/tahunan ke PDF atau CSV',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          ExportReportScreen(token: auth.sessionToken!),
                    ),
                  ),
                ),
              ),
              if (auth.user?.role == 'admin') ...[
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.admin_panel_settings_outlined),
                    title: const Text('Kategori bawaan (Admin)'),
                    subtitle: const Text(
                      'Kategori yang tersedia untuk semua pengguna',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            AdminCategoryScreen(token: auth.sessionToken!),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.people_outline),
                    title: const Text('Pengguna & statistik (Admin)'),
                    subtitle: const Text(
                      'Lihat pengguna, nonaktifkan akun, dan statistik aplikasi',
                    ),
                    trailing: const Icon(Icons.chevron_right),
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
