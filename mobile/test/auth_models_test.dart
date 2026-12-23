import 'package:flutter_test/flutter_test.dart';
import 'package:sakuku/features/auth/data/auth_models.dart';

void main() {
  test('AuthSession maps login response', () {
    final session = AuthSession.fromLoginJson({
      'success': true,
      'message': 'Login berhasil.',
      'data': {
        'access_token': 'session-token',
        'token_type': 'Bearer',
        'user': {
          'id': 7,
          'name': 'Pengguna',
          'email': 'pengguna@example.com',
          'photo_url': null,
          'currency': 'IDR',
          'role': 'pengguna',
          'is_active': true,
        },
      },
    });

    expect(session.token, 'session-token');
    expect(session.user.id, 7);
    expect(session.user.role, 'pengguna');
    expect(session.user.isActive, isTrue);
    expect(session.user.dailyReminderTime, '20:00');
  });

  test('AuthUser keeps a disabled daily reminder from the backend', () {
    final user = AuthUser.fromJson({
      'id': 7,
      'name': 'Pengguna',
      'email': 'pengguna@example.com',
      'photo_url': null,
      'currency': 'IDR',
      'daily_reminder_time': null,
      'role': 'pengguna',
      'is_active': true,
    });

    expect(user.dailyReminderTime, isNull);
  });
}
