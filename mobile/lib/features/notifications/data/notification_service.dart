// ignore_for_file: prefer_initializing_formals

import 'dart:convert';
import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../core/config/api_config.dart';
import '../../../core/network/api_client.dart';
import '../../budget/presentation/budget_list_screen.dart';
import '../../transactions/data/offline_sync_service.dart';
import 'bank_notification_models.dart';
import 'notification_action_handler.dart';
import 'notification_copy.dart';
import 'notification_payload.dart';
import 'notification_storage.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

class NotificationService extends ChangeNotifier {
  NotificationService({
    required ApiClient apiClient,
    required String? Function() sessionTokenProvider,
    required NotificationStorage storage,
    FirebaseMessaging? messaging,
    FlutterLocalNotificationsPlugin? localNotifications,
  }) : _apiClient = apiClient,
       _sessionTokenProvider = sessionTokenProvider,
       _storage = storage,
       _messaging = messaging ?? FirebaseMessaging.instance,
       _localNotifications =
           localNotifications ?? FlutterLocalNotificationsPlugin();

  final ApiClient _apiClient;
  final String? Function() _sessionTokenProvider;
  final NotificationStorage _storage;
  final FirebaseMessaging _messaging;
  final FlutterLocalNotificationsPlugin _localNotifications;
  static const _channel = AndroidNotificationChannel(
    'sakuku_notifications',
    'Notifikasi SakuKu',
    description: 'Peringatan anggaran dan pengingat harian',
    importance: Importance.high,
  );
  static const _recordingChannel = AndroidNotificationChannel(
    'sakuku_recording_confirmations',
    NotificationCopy.confirmationChannel,
    description: NotificationCopy.confirmationChannelDescription,
    importance: Importance.high,
  );

  GlobalKey<NavigatorState>? _navigatorKey;
  Future<void> Function(String identity, String action)? _a11ActionHandler;
  void Function(String identity)? _a11EditHandler;
  VoidCallback? _a11QueueHandler;
  bool _permissionGranted = false;
  bool _a11NotificationPermissionGranted = false;
  bool _dailyReminderEnabled = true;

  bool get dailyReminderEnabled => _dailyReminderEnabled;
  bool get a11NotificationPermissionGranted =>
      _a11NotificationPermissionGranted;

  void attachA11Handlers({
    required Future<void> Function(String identity, String action) onAction,
    required void Function(String identity) onEdit,
    required VoidCallback onOpenQueue,
  }) {
    _a11ActionHandler = onAction;
    _a11EditHandler = onEdit;
    _a11QueueHandler = onOpenQueue;
  }

  Future<void> initialize(GlobalKey<NavigatorState> navigatorKey) async {
    _navigatorKey = navigatorKey;
    _dailyReminderEnabled = await _storage.readDailyReminderEnabled();

    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (response) {
        _handleNotificationResponse(response);
      },
      onDidReceiveBackgroundNotificationResponse:
          notificationActionBackgroundCallback,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);
    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.deleteNotificationChannel(channelId: 'sakuku_a11_confirmations');
    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_recordingChannel);
    await refreshA11NotificationPermission();

    FirebaseMessaging.onMessage.listen(_onForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_onMessageOpenedApp);
    // ignore: deprecated_member_use
    _messaging.onTokenRefresh.listen(_onTokenRefresh);
    notifyListeners();
  }

  Future<void> handleInitialMessage() async {
    final launchDetails = await _localNotifications
        .getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp ?? false) {
      final response = launchDetails?.notificationResponse;
      if (response != null) {
        _handleNotificationResponse(response);
      }
    }
    final message = await _messaging.getInitialMessage();
    if (message != null) {
      _openData(message.data);
    }
  }

  Future<bool> refreshA11NotificationPermission() async {
    final enabled = await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.areNotificationsEnabled();
    _a11NotificationPermissionGranted = enabled ?? false;
    notifyListeners();
    return _a11NotificationPermissionGranted;
  }

  Future<bool> requestA11NotificationPermission() async {
    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    return refreshA11NotificationPermission();
  }

  Future<bool> showA11Confirmation(BankNotificationCandidate candidate) async {
    if (!_a11NotificationPermissionGranted) {
      return false;
    }
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _recordingChannel.id,
        _recordingChannel.name,
        channelDescription: _recordingChannel.description,
        importance: Importance.high,
        priority: Priority.high,
        actions: const [
          AndroidNotificationAction('yes', 'Ya', cancelNotification: true),
          AndroidNotificationAction(
            'edit',
            'Edit',
            showsUserInterface: true,
            cancelNotification: true,
          ),
          AndroidNotificationAction('no', 'Tidak', cancelNotification: true),
        ],
      ),
    );
    await _localNotifications.show(
      id: candidate.notificationId,
      title: 'SakuKu',
      body: NotificationCopy.confirmationBody(candidate),
      notificationDetails: details,
      payload: jsonEncode({
        'type': 'recording_confirmation',
        'identity': candidate.identity,
        'api_base_url': ApiConfig.baseUrl,
      }),
    );
    return true;
  }

  Future<void> showAutomaticRecordingInfo(
    BankNotificationCandidate candidate,
    OfflineSubmissionResult result,
  ) async {
    if (!_a11NotificationPermissionGranted) {
      return;
    }
    final queuedOffline = result.status == OfflineSubmissionStatus.queued;
    await _localNotifications.show(
      id: candidate.notificationId,
      title: 'SakuKu',
      body: NotificationCopy.automaticRecordingBody(
        candidate,
        queuedOffline: queuedOffline,
      ),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _recordingChannel.id,
          _recordingChannel.name,
          channelDescription: _recordingChannel.description,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: jsonEncode({'type': 'recording_info'}),
    );
  }

  Future<void> cancelA11Confirmation(String identity) {
    return _localNotifications.cancel(id: notificationIdForIdentity(identity));
  }

  Future<void> registerAfterLogin(String sessionToken) async {
    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      _permissionGranted =
          settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;

      if (!_permissionGranted) {
        debugPrint('Izin notifikasi ditolak.');
        return;
      }

      // ignore: deprecated_member_use
      final token = await _messaging.getToken();
      if (token != null) {
        await _registerToken(sessionToken, token);
      }
    } on Object {
      debugPrint('Pendaftaran token FCM gagal.');
    }
  }

  Future<void> deleteToken(String sessionToken) async {
    try {
      // ignore: deprecated_member_use
      final token = await _messaging.getToken();
      if (token != null) {
        await _apiClient.deleteDeviceToken(sessionToken, token);
      }
      // ignore: deprecated_member_use
      await _messaging.deleteToken();
    } on Object {
      debugPrint('Penghapusan token FCM gagal.');
    }
  }

  Future<void> setDailyReminderEnabled(bool enabled) async {
    await _storage.writeDailyReminderEnabled(enabled);
    _dailyReminderEnabled = enabled;
    notifyListeners();
  }

  Future<void> _registerToken(String sessionToken, String token) async {
    final platform = defaultTargetPlatform == TargetPlatform.iOS
        ? 'ios'
        : 'android';
    await _apiClient.registerDeviceToken(
      sessionToken,
      token: token,
      platform: platform,
    );
  }

  void _onForegroundMessage(RemoteMessage message) {
    final notification = message.notification;
    if (notification == null) {
      return;
    }

    final destination = notificationDestination(message.data);
    if (destination == NotificationDestination.transactions &&
        !_dailyReminderEnabled) {
      return;
    }

    _localNotifications.show(
      id: message.hashCode,
      title: notification.title ?? 'SakuKu',
      body: notification.body ?? '',
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }

  void _onMessageOpenedApp(RemoteMessage message) {
    _openData(message.data);
  }

  void _onTokenRefresh(String token) {
    final sessionToken = _sessionTokenProvider();
    if (!_permissionGranted || sessionToken == null) {
      return;
    }
    _registerToken(sessionToken, token).catchError((Object _) {
      debugPrint('Pembaruan token FCM gagal.');
    });
  }

  void _handleNotificationResponse(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null || payload.isEmpty) {
      return;
    }
    try {
      final data = jsonDecode(payload);
      if (data is! Map<String, dynamic> ||
          (data['type'] != 'recording_confirmation' &&
              data['type'] != 'a11_confirmation') ||
          data['identity'] is! String) {
        _openData(data is Map<String, dynamic> ? data : const {});
        return;
      }
      final identity = data['identity'] as String;
      final actionId = response.actionId;
      if (actionId == 'yes' || actionId == 'no') {
        final handler = _a11ActionHandler;
        if (handler != null) {
          unawaited(_runA11Action(handler, identity, actionId!));
        }
        return;
      }
      if (actionId == 'edit') {
        _a11EditHandler?.call(identity);
        return;
      }
      _a11QueueHandler?.call();
    } on FormatException catch (error) {
      debugPrint('Payload notifikasi tidak valid: $error');
    }
  }

  Future<void> _runA11Action(
    Future<void> Function(String identity, String action) handler,
    String identity,
    String action,
  ) async {
    try {
      await handler(identity, action);
    } on Object {
      await _showA11ActionFailure(identity);
    }
  }

  Future<void> _showA11ActionFailure(String identity) async {
    await _localNotifications.show(
      id: notificationIdForIdentity(identity),
      title: 'SakuKu belum dapat mencatat transaksi',
      body: NotificationCopy.retryFromQueue,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _recordingChannel.id,
          _recordingChannel.name,
          channelDescription: _recordingChannel.description,
          importance: Importance.high,
          priority: Priority.high,
          actions: const [
            AndroidNotificationAction(
              'edit',
              'Buka SakuKu',
              showsUserInterface: true,
            ),
          ],
        ),
      ),
      payload: jsonEncode({
        'type': 'recording_confirmation',
        'identity': identity,
        'api_base_url': ApiConfig.baseUrl,
      }),
    );
  }

  void _openData(Map<String, dynamic> data) {
    if (notificationDestination(data) != NotificationDestination.budget) {
      return;
    }
    _navigatorKey?.currentState?.push(
      MaterialPageRoute<void>(builder: (_) => const BudgetListScreen()),
    );
  }
}
