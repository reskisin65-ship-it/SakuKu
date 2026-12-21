import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/data/auth_controller.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthController>(
      builder: (context, auth, _) {
        return Scaffold(
          appBar: AppBar(title: const Text('Pengaturan')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ListTile(
                leading: const Icon(Icons.person),
                title: Text(auth.user?.name ?? ''),
                subtitle: Text(auth.user?.email ?? ''),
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
