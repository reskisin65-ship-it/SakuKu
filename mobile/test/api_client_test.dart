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
}
