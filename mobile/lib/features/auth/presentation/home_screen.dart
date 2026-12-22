import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/finance_widgets.dart';
import '../../budget/presentation/budget_list_screen.dart';
import '../../home/presentation/home_dashboard_screen.dart';
import '../../home/presentation/settings_screen.dart';
import '../../wallet/presentation/wallet_list_screen.dart';
import '../data/auth_controller.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthController>(
      builder: (context, auth, _) {
        if (auth.user == null) {
          return const SizedBox.shrink();
        }

        return Scaffold(
          body: IndexedStack(
            index: _selectedIndex,
            children: const [
              HomeDashboardScreen(),
              WalletListScreen(),
              BudgetListScreen(),
              SettingsScreen(),
            ],
          ),
          bottomNavigationBar: FinanceNavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) {
              setState(() => _selectedIndex = index);
            },
          ),
        );
      },
    );
  }
}
