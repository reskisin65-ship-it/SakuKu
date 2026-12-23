import '../../wallet/data/wallet_format.dart';

class AuthUser {
  AuthUser({
    required this.id,
    required this.name,
    required this.email,
    required this.photoUrl,
    required this.currency,
    this.dailyReminderTime = '20:00',
    required this.role,
    required this.isActive,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: json['id'] as int,
      name: json['name'] as String,
      email: json['email'] as String,
      photoUrl: json['photo_url'] as String?,
      currency: activeCurrency = json['currency'] as String,
      dailyReminderTime: json.containsKey('daily_reminder_time')
          ? json['daily_reminder_time'] as String?
          : '20:00',
      role: json['role'] as String,
      isActive: json['is_active'] as bool,
    );
  }

  final int id;
  final String name;
  final String email;
  final String? photoUrl;
  final String currency;
  final String? dailyReminderTime;
  final String role;
  final bool isActive;
}

class AuthSession {
  AuthSession({required this.token, required this.user});

  factory AuthSession.fromLoginJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>;
    return AuthSession(
      token: data['access_token'] as String,
      user: AuthUser.fromJson(data['user'] as Map<String, dynamic>),
    );
  }

  final String token;
  final AuthUser user;
}
