import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/network/api_client.dart';
import '../../../core/storage/session_storage.dart';
import '../../notifications/data/notification_service.dart';
import '../../shortcuts/data/quick_shortcut_widget_service.dart';
import '../../transactions/data/offline_sync_service.dart';
import 'auth_models.dart';

class AuthController extends ChangeNotifier {
  AuthController({
    required this._firebaseAuth,
    required this._googleSignIn,
    required this._apiClient,
    required this._sessionStorage,
    QuickShortcutWidgetService? widgetService,
  }) : _widgetService = widgetService ?? QuickShortcutWidgetService();

  final FirebaseAuth _firebaseAuth;
  final GoogleSignIn _googleSignIn;
  final ApiClient _apiClient;
  final SessionStorage _sessionStorage;
  final QuickShortcutWidgetService _widgetService;
  NotificationService? _notificationService;
  OfflineSyncService? _offlineSyncService;

  bool _loading = true;
  String? _error;
  bool _reminderSaving = false;
  String? _reminderError;
  AuthUser? _user;
  String? _sessionToken;

  bool get loading => _loading;
  String? get error => _error;
  bool get reminderSaving => _reminderSaving;
  String? get reminderError => _reminderError;
  AuthUser? get user => _user;
  String? get sessionToken => _sessionToken;

  void attachNotificationService(NotificationService service) {
    _notificationService = service;
  }

  void attachOfflineSyncService(OfflineSyncService service) {
    _offlineSyncService = service;
  }

  Future<void> initialize() async {
    _loading = true;
    notifyListeners();

    final token = await _sessionStorage.readToken();
    if (token == null) {
      _loading = false;
      notifyListeners();
      return;
    }

    try {
      final response = await _apiClient.me(token);
      _sessionToken = token;
      _user = AuthUser.fromJson(response['data'] as Map<String, dynamic>);
      await _notificationService?.setDailyReminderEnabled(
        _user!.dailyReminderTime != null,
      );
      await _notificationService?.registerAfterLogin(token);
      await _offlineSyncService?.sync();
    } on ApiException catch (error) {
      if (error.statusCode == 401 || error.statusCode == 403) {
        await _sessionStorage.deleteToken();
      } else {
        _error = error.message;
      }
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    return _run(() async {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await credential.user?.updateDisplayName(name);
      await _exchangeFirebaseToken();
    });
  }

  Future<bool> login({required String email, required String password}) async {
    return _run(() async {
      await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      await _exchangeFirebaseToken();
    });
  }

  Future<bool> loginWithGoogle() async {
    return _run(() async {
      final googleAccount = await _googleSignIn.authenticate();
      final idToken = googleAccount.authentication.idToken;
      if (idToken == null) {
        throw Exception('Google ID Token tidak tersedia.');
      }

      final credential = GoogleAuthProvider.credential(idToken: idToken);
      await _firebaseAuth.signInWithCredential(credential);
      await _exchangeFirebaseToken();
    });
  }
  // Hanya akun email yang punya kata sandi
  bool get hasPassword =>
      _firebaseAuth.currentUser?.providerData.any(
        (p) => p.providerId == 'password',
      ) ??
      false;

  // Hasil null artinya berhasil, selain itu berisi pesan error
    Future<String?> updateName(String name, [String? currency]) async {
    try {
      final response = await _apiClient.updateProfile(
        _sessionToken!,
        name,
        currency ?? _user!.currency,
      );
      _user = AuthUser.fromJson(response['data'] as Map<String, dynamic>);
      notifyListeners();
      return null;
    } on ApiException catch (error) {
      return error.message;
    } catch (_) {
      return 'Gagal menyimpan. Periksa koneksi.';
    }
  }

  Future<void> updateDailyReminderTime(String? time) async {
    _reminderSaving = true;
    _reminderError = null;
    notifyListeners();

    try {
      final token = _sessionToken;
      if (token == null) {
        _reminderError = 'Sesi berakhir. Masuk kembali untuk menyimpan.';
        return;
      }

      final response = await _apiClient.updateDailyReminderTime(token, time);
      _user = AuthUser.fromJson(response['data'] as Map<String, dynamic>);
      await _notificationService?.setDailyReminderEnabled(time != null);
    } on ApiException catch (error) {
      _reminderError = error.message;
    } on Object catch (error, stackTrace) {
      debugPrint('Gagal menyimpan jam pengingat: $error\n$stackTrace');
      _reminderError = 'Gagal menyimpan jam pengingat. Periksa koneksi.';
    } finally {
      _reminderSaving = false;
      notifyListeners();
    }
  }

    // Unggah foto profil, hasil null artinya berhasil
  Future<String?> updatePhoto(String path) async {
    try {
      final response = await _apiClient.uploadPhoto(_sessionToken!, path);
      _user = AuthUser.fromJson(response['data'] as Map<String, dynamic>);
      notifyListeners();
      return null;
    } on ApiException catch (error) {
      return error.message;
    } catch (_) {
      return 'Gagal mengunggah foto. Periksa koneksi.';
    }
  }

  Future<String?> changePassword(String oldPassword, String newPassword) async {
    try {
      final user = _firebaseAuth.currentUser!;
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(
          email: user.email!,
          password: oldPassword,
        ),
      );
      await user.updatePassword(newPassword);
      return null;
    } on FirebaseAuthException catch (error) {
      return _firebaseError(error.code);
    } catch (_) {
      return 'Gagal mengganti kata sandi.';
    }
  }

  Future<bool> logout() async {
    final token = _sessionToken;
    if (token != null) {
      await _notificationService?.deleteToken(token);
    }
    try {
      if (token != null) {
        await _apiClient.logout(token);
      }
    } on ApiException {
      // Local session cleanup remains authoritative when the network fails.
    }

    await _sessionStorage.deleteToken();
    await _widgetService.clearWidgetSummary();
    await _firebaseAuth.signOut();
    await _googleSignIn.signOut();
    _sessionToken = null;
    _user = null;
    _error = null;
    notifyListeners();
    return true;
  }

  Future<bool> _run(Future<void> Function() action) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      await action();
      return true;
    } on FirebaseAuthException catch (error) {
      _error = _firebaseError(error.code);
    } on ApiException catch (error) {
      _error = error.message;
    } catch (_) {
      _error = 'Autentikasi gagal. Periksa koneksi dan coba lagi.';
    } finally {
      _loading = false;
      notifyListeners();
    }
    return false;
  }

  Future<void> _exchangeFirebaseToken() async {
    final idToken = await _firebaseAuth.currentUser?.getIdToken();
    if (idToken == null) {
      throw Exception('Firebase ID Token tidak tersedia.');
    }

    final response = await _apiClient.firebaseLogin(idToken);
    final session = AuthSession.fromLoginJson(response);
    await _sessionStorage.writeToken(session.token);
    _sessionToken = session.token;
    _user = session.user;
    await _notificationService?.setDailyReminderEnabled(
      session.user.dailyReminderTime != null,
    );
    await _notificationService?.registerAfterLogin(session.token);
    await _offlineSyncService?.sync();
  }

  String _firebaseError(String code) {
    return switch (code) {
      'invalid-email' => 'Format email tidak valid.',
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' => 'Email atau kata sandi salah.',
      'email-already-in-use' => 'Email sudah terdaftar.',
      'weak-password' => 'Kata sandi terlalu lemah.',
      'network-request-failed' => 'Koneksi jaringan gagal.',
      'account-exists-with-different-credential' =>
        'Email sudah digunakan oleh metode login lain.',
      _ => 'Autentikasi Firebase gagal.',
    };
  }
}
