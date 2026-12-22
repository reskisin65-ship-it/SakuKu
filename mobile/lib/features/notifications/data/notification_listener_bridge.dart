import 'dart:async';

import 'package:flutter/services.dart';

class InstalledNotificationApp {
  const InstalledNotificationApp({
    required this.packageName,
    required this.label,
    required this.iconBytes,
  });

  final String packageName;
  final String label;
  final Uint8List iconBytes;
}

class NotificationListenerBridge {
  NotificationListenerBridge({
    MethodChannel? methodChannel,
    EventChannel? eventChannel,
  }) : _methodChannel =
           methodChannel ?? const MethodChannel('sakuku/notification_listener'),
       _eventChannel =
           eventChannel ??
           const EventChannel('sakuku/notification_listener_events');

  final MethodChannel _methodChannel;
  final EventChannel _eventChannel;
  StreamSubscription<dynamic>? _subscription;

  Future<void> initialize(void Function(Map<String, dynamic>) onEvent) async {
    await _subscription?.cancel();
    _subscription = _eventChannel.receiveBroadcastStream().listen((event) {
      if (event is Map) {
        onEvent(Map<String, dynamic>.from(event));
      }
    });
  }

  Future<bool> isPermissionGranted() async {
    return await _methodChannel.invokeMethod<bool>('isPermissionGranted') ??
        false;
  }

  Future<void> openSettings() async {
    await _methodChannel.invokeMethod<void>('openSettings');
  }

  Future<void> setEnabledPackages(List<String> packages) async {
    await _methodChannel.invokeMethod<void>('setEnabledPackages', packages);
  }

  Future<List<InstalledNotificationApp>> getInstalledApps({
    List<String>? packageNames,
  }) async {
    final result = await _methodChannel.invokeMethod<List<dynamic>>(
      'getInstalledApps',
      packageNames,
    );
    return [
      for (final item in result ?? const [])
        if (item is Map &&
            item['packageName'] is String &&
            item['label'] is String &&
            item['icon'] is Uint8List)
          InstalledNotificationApp(
            packageName: item['packageName'] as String,
            label: item['label'] as String,
            iconBytes: item['icon'] as Uint8List,
          ),
    ];
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
  }
}
