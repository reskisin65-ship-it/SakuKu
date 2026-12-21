import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class NotificationStorage {
  NotificationStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const String _dailyReminderKey = 'sakuku_daily_reminder_enabled';

  Future<bool> readDailyReminderEnabled() async {
    final value = await _storage.read(key: _dailyReminderKey);
    return value == null || value == 'true';
  }

  Future<void> writeDailyReminderEnabled(bool enabled) {
    return _storage.write(key: _dailyReminderKey, value: enabled.toString());
  }
}
