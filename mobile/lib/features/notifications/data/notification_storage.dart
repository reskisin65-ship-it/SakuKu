import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class NotificationStorage {
  NotificationStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const String _dailyReminderKey = 'sakuku_daily_reminder_enabled';
  static const String _listenerSourcesKey =
      'sakuku_notification_listener_sources';
  static const String _listenerSourceKindsKey =
      'sakuku_notification_listener_source_kinds';
  static const String _autoRecordA11Key = 'sakuku_a11_auto_record';
  static const String _recordingNotificationsKey =
      'sakuku_recording_notifications_enabled';
  static const String _a11CategoryIdsKey = 'sakuku_a11_category_ids';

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

  Future<Map<String, String>> readNotificationListenerSourceKinds() async {
    final value = await _storage.read(key: _listenerSourceKindsKey);
    if (value == null || value.isEmpty) {
      return {};
    }
    final decoded = jsonDecode(value);
    if (decoded is! Map) {
      return {};
    }
    return {
      for (final entry in decoded.entries)
        if (entry.key is String && entry.value is String)
          entry.key as String: entry.value as String,
    };
  }

  Future<void> writeNotificationListenerSourceKinds(
    Map<String, String> sourceKinds,
  ) {
    return _storage.write(
      key: _listenerSourceKindsKey,
      value: jsonEncode(sourceKinds),
    );
  }

  Future<bool> readA11AutoRecordEnabled() async =>
      await _storage.read(key: _autoRecordA11Key) == 'true';

  Future<void> writeA11AutoRecordEnabled(bool enabled) {
    return _storage.write(key: _autoRecordA11Key, value: enabled.toString());
  }

  Future<bool> readRecordingNotificationsEnabled() async {
    final value = await _storage.read(key: _recordingNotificationsKey);
    return value == null || value == 'true';
  }

  Future<void> writeRecordingNotificationsEnabled(bool enabled) {
    return _storage.write(
      key: _recordingNotificationsKey,
      value: enabled.toString(),
    );
  }

  Future<Map<String, int>> readA11CategoryIds() async {
    final value = await _storage.read(key: _a11CategoryIdsKey);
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

  Future<void> writeA11CategoryIds(Map<String, int> categoryIds) {
    return _storage.write(
      key: _a11CategoryIdsKey,
      value: jsonEncode(categoryIds),
    );
  }

  Future<int?> readA11CategoryId(String transactionType) async =>
      (await readA11CategoryIds())[transactionType];
}
