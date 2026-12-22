import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../features/security/presentation/app_lock_gate.dart';

class SakukuApp extends StatelessWidget {
  const SakukuApp({super.key, required this.navigatorKey});

  final GlobalKey<NavigatorState> navigatorKey;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'SakuKu',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const AppLockGate(),
    );
  }
}
