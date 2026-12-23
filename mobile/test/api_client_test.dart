import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuku/core/network/api_client.dart';

void main() {
  test('firebaseLogin maps successful response', () async {
    final client = ApiClient(
      client: MockClient((request) async {
        expect(request.headers['Accept'], 'application/json');
        expect(request.headers['Content-Type'], 'application/json');
        expect(jsonDecode(request.body), {'id_token': 'firebase-token'});
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Login berhasil.',
            'data': {},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final response = await client.firebaseLogin('firebase-token');
    expect(response['success'], isTrue);
  });

  test(
    'daily reminder update sends the selected time to the user endpoint',
    () async {
      final client = ApiClient(
        baseUrl: 'https://api.sakuku.test/api/v1',
        client: MockClient((request) async {
          expect(request.method, 'PUT');
          expect(request.url.path, '/api/v1/me/daily-reminder');
          expect(request.headers['Authorization'], 'Bearer session-token');
          expect(jsonDecode(request.body), {'daily_reminder_time': '21:30'});
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'Permintaan berhasil.',
              'data': {'daily_reminder_time': '21:30'},
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );

      final response = await client.updateDailyReminderTime(
        'session-token',
        '21:30',
      );

      expect(response['data']['daily_reminder_time'], '21:30');
    },
  );

  test('api client exposes backend error message', () async {
    final client = ApiClient(
      client: MockClient((request) async {
        return http.Response(
          jsonEncode({
            'success': false,
            'message': 'Firebase ID Token tidak valid.',
            'errors': {},
          }),
          401,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    await expectLater(
      client.firebaseLogin('invalid-token'),
      throwsA(
        isA<ApiException>()
            .having((error) => error.statusCode, 'statusCode', 401)
            .having(
              (error) => error.message,
              'message',
              'Firebase ID Token tidak valid.',
            ),
      ),
    );
  });

  test('api client maps field errors from 422 response', () async {
    final client = ApiClient(
      client: MockClient((request) async {
        return http.Response(
          jsonEncode({
            'success': false,
            'message': 'Data permintaan tidak valid.',
            'errors': {
              'initial_balance': [
                'Saldo awal tidak dapat diubah setelah dompet memiliki transaksi.',
              ],
            },
          }),
          422,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    await expectLater(
      client.updateWallet('session-token', 1, {'initial_balance': 500}),
      throwsA(
        isA<ApiException>()
            .having((error) => error.statusCode, 'statusCode', 422)
            .having(
              (error) => error.fieldErrors['initial_balance'],
              'initial_balance error',
              [
                'Saldo awal tidak dapat diubah setelah dompet memiliki transaksi.',
              ],
            ),
      ),
    );
  });

  test('wallets sends bearer token and archived query', () async {
    final client = ApiClient(
      client: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.query, 'include_archived=1');
        expect(request.headers['Authorization'], 'Bearer session-token');
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Permintaan berhasil.',
            'data': {'wallets': [], 'total_balance': 0},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final response = await client.wallets(
      'session-token',
      includeArchived: true,
    );
    expect(response['data']['wallets'], isEmpty);
  });

  test('budgets sends bearer token and period query', () async {
    final client = ApiClient(
      client: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.query, 'month=12&year=2026');
        expect(request.headers['Authorization'], 'Bearer session-token');
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Permintaan berhasil.',
            'data': {'budgets': []},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final response = await client.budgets('session-token', 12, 2026);
    expect(response['data']['budgets'], isEmpty);
  });

  test('categories sends expense type filter', () async {
    final client = ApiClient(
      client: MockClient((request) async {
        expect(request.url.query, 'type=pengeluaran');
        expect(request.headers['Authorization'], 'Bearer session-token');
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Permintaan berhasil.',
            'data': {'categories': []},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final response = await client.categories('session-token', 'pengeluaran');
    expect(response['data']['categories'], isEmpty);
  });

  test('home sends bearer token and period query', () async {
    final client = ApiClient(
      client: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.query, 'month=12&year=2026');
        expect(request.headers['Authorization'], 'Bearer session-token');
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Permintaan berhasil.',
            'data': {
              'user': {
                'name': 'Reski',
                'email': 'reski@example.com',
                'role': 'pengguna',
              },
              'period': {'month': 12, 'year': 2026},
              'total_balance': 0,
              'wallets': [],
              'summary': {'income': 0, 'expense': 0, 'net': 0},
              'expense_by_category': [],
              'budgets': [],
              'recent_transactions': [],
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final response = await client.home('session-token', 12, 2026);
    expect(response['data']['period']['month'], 12);
  });

  test(
    'financial insights sends the selected period and bearer token',
    () async {
      final client = ApiClient(
        baseUrl: 'https://api.sakuku.test/api/v1',
        client: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/api/v1/insights');
          expect(request.url.queryParameters, {'month': '7', 'year': '2026'});
          expect(request.headers['Authorization'], 'Bearer session-token');
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'Permintaan berhasil.',
              'data': {
                'period': {'month': 7, 'year': 2026},
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );

      final response = await client.financialInsights(
        'session-token',
        month: 7,
        year: 2026,
      );

      expect(response['data']['period']['month'], 7);
    },
  );
}
