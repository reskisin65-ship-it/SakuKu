import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/auth_controller.dart';
import '../../budget/presentation/budget_list_screen.dart';
import '../../wallet/presentation/wallet_list_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthController>(
      builder: (context, auth, _) {
        final user = auth.user!;
        return Scaffold(
          appBar: AppBar(
            title: const Text('SakuKu'),
            actions: [
              IconButton(
                tooltip: 'Logout',
                onPressed: auth.loading ? null : () => auth.logout(),
                icon: const Icon(Icons.logout),
              ),
            ],
          ),
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Halo, ${user.name}',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 16),
                Text(user.email),
                Text('Role: ${user.role}'),
                Text('Mata uang: ${user.currency}'),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const WalletListScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.account_balance_wallet),
                  label: const Text('Kelola Dompet'),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const BudgetListScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.pie_chart),
                  label: const Text('Kelola Anggaran'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
