import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/data/auth_controller.dart';
import '../../category/category_screen.dart'; // BARU
import '../../notifications/data/notification_service.dart';
import '../../profile/profile_screen.dart';
import '../../notifications/presentation/notification_listener_settings.dart';
import '../../security/presentation/security_settings.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<AuthController, NotificationService>(
      builder: (context, auth, notifications, _) {
        return Scaffold(
          appBar: AppBar(title: const Text('Pengaturan')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
                            ListTile(
                leading: const Icon(Icons.person),
                title: Text(auth.user?.name ?? ''),
                subtitle: Text(auth.user?.email ?? ''),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => ProfileScreen(auth: auth),
                  ),
                ),
              ),
              const Divider(),
              // BARU: menu kategori pribadi
              ListTile(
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
              const Divider(),
              SecuritySettings(auth: auth),
              const Divider(),
              const NotificationListenerSettings(),
              const Divider(),
              SwitchListTile(
                secondary: const Icon(Icons.notifications_outlined),
                title: const Text('Pengingat harian'),
                subtitle: const Text('Pengingat pencatatan pukul 20.00'),
                value: notifications.dailyReminderEnabled,
                onChanged: notifications.setDailyReminderEnabled,
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Logout'),
                onTap: auth.loading ? null : () => auth.logout(),
              ),
            ],
          ),
        );
      },
    );
  }
}