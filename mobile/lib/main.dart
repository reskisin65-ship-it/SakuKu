import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:provider/provider.dart';

import 'app/sakuku_app.dart';
import 'core/network/api_client.dart';
import 'core/storage/session_storage.dart';
import 'features/auth/data/auth_controller.dart';
import 'features/budget/data/budget_controller.dart';
import 'features/budget/data/budget_repository.dart';
import 'features/home/data/home_controller.dart';
import 'features/home/data/home_repository.dart';
import 'features/notifications/data/notification_service.dart';
import 'features/notifications/data/notification_storage.dart';
import 'features/notifications/data/notification_confirmation_queue.dart';
import 'features/notifications/data/notification_listener_bridge.dart';
import 'features/notifications/data/notification_listener_controller.dart';
import 'features/notifications/presentation/notification_confirmation_screen.dart';
import 'features/home/presentation/settings_screen.dart';
import 'features/security/data/app_lock_controller.dart';
import 'features/security/data/app_security_storage.dart';
import 'features/security/data/balance_visibility_controller.dart';
import 'features/transactions/data/connectivity_monitor.dart';
import 'features/transactions/data/offline_sync_service.dart';
import 'features/transactions/data/offline_transaction_queue.dart';
import 'features/wallet/data/wallet_controller.dart';
import 'features/wallet/data/wallet_repository.dart';
//danies
import 'features/transactions/data/transaction_repository.dart';
import 'features/analytics/data/analytics_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  await GoogleSignIn.instance.initialize();

  final authController = AuthController(
    firebaseAuth: FirebaseAuth.instance,
    googleSignIn: GoogleSignIn.instance,
    apiClient: ApiClient(),
    sessionStorage: SessionStorage(),
  );
  final apiClient = ApiClient();
  final notificationService = NotificationService(
    apiClient: apiClient,
    sessionTokenProvider: () => authController.sessionToken,
    storage: NotificationStorage(),
  );
  authController.attachNotificationService(notificationService);
  final offlineSyncService = OfflineSyncService(
    apiClient: apiClient,
    sessionTokenProvider: () => authController.sessionToken,
    queue: OfflineTransactionQueue(),
    connectivity: ConnectivityPlusMonitor(Connectivity()),
  );
  authController.attachOfflineSyncService(offlineSyncService);
final walletController = WalletController(
    repository: WalletRepository(
      apiClient: apiClient,
      sessionTokenProvider: () => authController.sessionToken,
    ),
  );
  final transactionRepository = TransactionRepository(
    apiClient: apiClient,
    sessionTokenProvider: () => authController.sessionToken,
  );
  final analyticsRepository = AnalyticsRepository(
    apiClient: apiClient,
    sessionTokenProvider: () => authController.sessionToken,
  );
  final budgetController = BudgetController(
    repository: BudgetRepository(
      apiClient: apiClient,
      sessionTokenProvider: () => authController.sessionToken,
    ),
  );
  final navigatorKey = GlobalKey<NavigatorState>();
  final notificationListenerController = NotificationListenerController(
    storage: NotificationStorage(),
    bridge: NotificationListenerBridge(),
    queue: NotificationConfirmationQueue(),
    offlineSync: offlineSyncService,
    showConfirmation: notificationService.showA11Confirmation,
    showAutomaticInfo: notificationService.showAutomaticRecordingInfo,
    cancelConfirmation: notificationService.cancelA11Confirmation,
  );
  notificationService.attachA11Handlers(
    onAction: notificationListenerController.handleLocalAction,
    onEdit: (identity) {
      _openA11Editor(navigatorKey, notificationListenerController, identity);
    },
    onOpenQueue: () {
      navigatorKey.currentState?.push(
        MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
      );
    },
  );
  await notificationService.initialize(navigatorKey);
  await notificationListenerController.initialize();
  final appSecurityStorage = SecureAppSecurityStorage();
  final appLockController = AppLockController(storage: appSecurityStorage);
  final balanceVisibilityController = BalanceVisibilityController(
    storage: appSecurityStorage,
  );
  await Future.wait([
    appLockController.initialize(),
    balanceVisibilityController.initialize(),
  ]);
  final homeController = HomeController(
    repository: HomeRepository(
      apiClient: apiClient,
      sessionTokenProvider: () => authController.sessionToken,
    ),
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authController),
        ChangeNotifierProvider.value(value: walletController),
        ChangeNotifierProvider.value(value: budgetController),
        ChangeNotifierProvider.value(value: homeController),
        Provider<TransactionRepository>.value(value: transactionRepository),
        Provider<AnalyticsRepository>.value(value: analyticsRepository),
        ChangeNotifierProvider.value(value: notificationService),
        ChangeNotifierProvider.value(value: offlineSyncService),
        ChangeNotifierProvider.value(value: notificationListenerController),
        ChangeNotifierProvider.value(value: appLockController),
        ChangeNotifierProvider.value(value: balanceVisibilityController),
      ],
      child: SakukuApp(navigatorKey: navigatorKey),
    ),
  );
  await notificationService.handleInitialMessage();
  await offlineSyncService.initialize();
}

void _openA11Editor(
  GlobalKey<NavigatorState> navigatorKey,
  NotificationListenerController listener,
  String identity,
) {
  unawaited(
    listener.pendingCandidate(identity).then((candidate) {
      if (candidate == null) {
        navigatorKey.currentState?.push(
          MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
        );
        return;
      }
      navigatorKey.currentState?.push(
        MaterialPageRoute<void>(
          builder: (_) => NotificationConfirmationScreen(
            candidate: candidate,
            initialWalletId: candidate.walletId,
            initialCategoryId: candidate.categoryId,
          ),
        ),
      );
    }),
  );
}
