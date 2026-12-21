// ignore_for_file: prefer_initializing_formals

import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../core/network/api_client.dart';
import '../../budget/presentation/budget_list_screen.dart';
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

  GlobalKey<NavigatorState>? _navigatorKey;
  bool _permissionGranted = false;
  bool _dailyReminderEnabled = true;

  bool get dailyReminderEnabled => _dailyReminderEnabled;

  Future<void> initialize(GlobalKey<NavigatorState> navigatorKey) async {
    _navigatorKey = navigatorKey;
    _dailyReminderEnabled = await _storage.readDailyReminderEnabled();

    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (response) {
        _openPayload(response.payload);
      },
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);

    FirebaseMessaging.onMessage.listen(_onForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_onMessageOpenedApp);
    // ignore: deprecated_member_use
    _messaging.onTokenRefresh.listen(_onTokenRefresh);
    notifyListeners();
  }

  Future<void> handleInitialMessage() async {
    final message = await _messaging.getInitialMessage();
    if (message != null) {
      _openData(message.data);
    }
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

  void _openPayload(String? payload) {
    if (payload == null || payload.isEmpty) {
      return;
    }
    try {
      final data = jsonDecode(payload);
      if (data is Map<String, dynamic>) {
        _openData(data);
      }
    } on FormatException catch (error) {
      debugPrint('Payload notifikasi tidak valid: $error');
    }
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
