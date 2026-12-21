import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../features/auth/data/auth_controller.dart';
import '../features/auth/presentation/auth_gate.dart';

class SakukuApp extends StatelessWidget {
  const SakukuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: context.read<AuthController>(),
      child: MaterialApp(
        title: 'SakuKu',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const AuthGate(),
      ),
    );
  }
}
