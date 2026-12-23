import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:sakuku/core/network/api_client.dart';
import 'package:sakuku/core/storage/session_storage.dart';
import 'package:sakuku/features/auth/data/auth_controller.dart';
import 'package:sakuku/features/auth/data/auth_models.dart';
import 'package:sakuku/features/auth/presentation/login_screen.dart';
import 'package:sakuku/features/auth/presentation/register_screen.dart';

void main() {
  testWidgets('successful registration returns home and shows one message', (
    tester,
  ) async {
    final auth = _TestAuthController(succeeds: true);
    await tester.pumpWidget(_TestApp(auth: auth));

    await _openRegister(tester);
    await _enterRegistration(tester);
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();

    expect(find.text('Beranda'), findsOneWidget);
    expect(find.byType(RegisterScreen), findsNothing);
    expect(
      find.text('Akun berhasil dibuat, selamat datang di SakuKu'),
      findsOneWidget,
    );
  });

  testWidgets('failed registration stays on register and shows the error', (
    tester,
  ) async {
    final auth = _TestAuthController(succeeds: false);
    await tester.pumpWidget(_TestApp(auth: auth));

    await _openRegister(tester);
    await _enterRegistration(tester);
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();

    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(find.text('Beranda'), findsNothing);
    expect(find.text('Email sudah terdaftar.'), findsOneWidget);
  });
}

Future<void> _openRegister(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Belum punya akun? Daftar'));
  await tester.tap(find.text('Belum punya akun? Daftar'));
  await tester.pumpAndSettle();
  expect(find.byType(RegisterScreen), findsOneWidget);
}

Future<void> _enterRegistration(WidgetTester tester) async {
  await tester.enterText(find.byType(TextFormField).at(0), 'Pengguna Tes');
  await tester.enterText(find.byType(TextFormField).at(1), 'tes@example.com');
  await tester.enterText(find.byType(TextFormField).at(2), 'rahasia123');
  await tester.enterText(find.byType(TextFormField).at(3), 'rahasia123');
}

class _TestApp extends StatelessWidget {
  const _TestApp({required this.auth});

  final _TestAuthController auth;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AuthController>.value(
      value: auth,
      child: MaterialApp(
        home: Consumer<AuthController>(
          builder: (context, auth, _) => auth.user == null
              ? const LoginScreen()
              : const Scaffold(body: Center(child: Text('Beranda'))),
        ),
      ),
    );
  }
}

class _TestAuthController extends AuthController {
  _TestAuthController({required this.succeeds})
    : super(
        firebaseAuth: _FakeFirebaseAuth(),
        googleSignIn: _FakeGoogleSignIn(),
        apiClient: ApiClient(
          client: MockClient(
            (_) async => throw StateError('Unexpected request'),
          ),
        ),
        sessionStorage: SessionStorage(),
      );

  final bool succeeds;
  AuthUser? _testUser;
  String? _testError;

  @override
  bool get loading => false;

  @override
  String? get error => _testError;

  @override
  AuthUser? get user => _testUser;

  @override
  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    if (succeeds) {
      _testUser = AuthUser(
        id: 1,
        name: name,
        email: email,
        photoUrl: null,
        currency: 'IDR',
        role: 'pengguna',
        isActive: true,
      );
    } else {
      _testError = 'Email sudah terdaftar.';
    }
    notifyListeners();
    return succeeds;
  }
}

class _FakeFirebaseAuth implements FirebaseAuth {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGoogleSignIn implements GoogleSignIn {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
