import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class NotificationStorage {
  NotificationStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const String _dailyReminderKey = 'sakuku_daily_reminder_enabled';
  static const String _listenerSourcesKey =
      'sakuku_notification_listener_sources';

  Future<bool> readDailyReminderEnabled() async {
    final value = await _storage.read(key: _dailyReminderKey);
    return value == null || value == 'true';
  }

  Future<void> writeDailyReminderEnabled(bool enabled) {
    return _storage.write(key: _dailyReminderKey, value: enabled.toString());
  }

  Future<Map<String, int>> readNotificationListenerSources() async {
    final value = await _storage.read(key: _listenerSourcesKey);
    if (value == null || value.isEmpty) {
      return {};
    }
    final decoded = jsonDecode(value);
    if (decoded is! Map) {
      return {};
    }
    return {
      for (final entry in decoded.entries)
        if (entry.key is String && entry.value is int)
          entry.key as String: entry.value as int,
    };
  }

  Future<void> writeNotificationListenerSources(Map<String, int> sources) {
    return _storage.write(key: _listenerSourcesKey, value: jsonEncode(sources));
  }
}
