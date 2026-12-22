import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/finance_widgets.dart';
import '../../auth/data/auth_controller.dart';
import '../../category/category_screen.dart';
import '../../notifications/data/notification_service.dart';
import '../../notifications/presentation/notification_listener_settings.dart';
import '../../profile/profile_screen.dart';
import '../../security/presentation/security_settings.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<AuthController, NotificationService>(
      builder: (context, auth, notifications, _) {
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
              const SizedBox(height: 22),
              const FinanceSectionHeading(title: 'Pengingat & keamanan'),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [
                      SwitchListTile(
                        secondary: const FinanceIconBadge(
                          icon: Icons.alarm_outlined,
                          backgroundColor: AppPalette.peach,
                          foregroundColor: AppPalette.peachInk,
                          size: 40,
                        ),
                        title: const Text('Pengingat harian'),
                        subtitle: const Text(
                          'Pengingat pencatatan pukul 20.00',
                        ),
                        value: notifications.dailyReminderEnabled,
                        onChanged: notifications.setDailyReminderEnabled,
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