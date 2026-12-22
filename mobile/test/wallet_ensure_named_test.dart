import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuku/core/network/api_client.dart';
import 'package:sakuku/features/wallet/data/wallet_controller.dart';
import 'package:sakuku/features/wallet/data/wallet_repository.dart';

void main() {
  test(
    'creates a zero-balance wallet when no normalized name matches',
    () async {
      var created = false;
      final controller = _controller(
        MockClient((request) async {
          if (request.method == 'GET' && request.url.query.isNotEmpty) {
            return _walletList([]);
          }
          if (request.method == 'POST' &&
              request.url.path.endsWith('/wallets')) {
            created = true;
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            expect(body['name'], 'DANA');
            expect(body['type'], 'e_wallet');
            expect(body['initial_balance'], 0);
            return _walletResponse(_wallet(id: 1, name: 'DANA'));
          }
          if (request.method == 'GET') {
            return _walletList([_wallet(id: 1, name: 'DANA')]);
          }
          throw StateError('Unexpected wallet request.');
        }),
      );
      addTearDown(controller.dispose);

      final wallet = await controller.ensureNamedWallet(
        name: ' DANA ',
        type: 'e_wallet',
      );

      expect(created, isTrue);
      expect(wallet?.id, 1);
      expect(controller.wallets, hasLength(1));
    },
  );

  test(
    'reuses case-insensitive existing wallet without creating a duplicate',
    () async {
      var createRequests = 0;
      final existing = _wallet(id: 2, name: 'seaBank');
      final controller = _controller(
        MockClient((request) async {
          if (request.method == 'GET' && request.url.query.isNotEmpty) {
            return _walletList([existing]);
          }
          if (request.method == 'GET') {
            return _walletList([existing]);
          }
          if (request.method == 'POST') {
            createRequests++;
          }
          throw StateError('Unexpected wallet request.');
        }),
      );
      addTearDown(controller.dispose);

      final wallet = await controller.ensureNamedWallet(
        name: ' SeaBank ',
        type: 'bank',
      );

      expect(wallet?.id, 2);
      expect(createRequests, 0);
    },
  );

  test('unarchives a matching wallet instead of creating another', () async {
    var unarchiveRequests = 0;
    final archived = _wallet(id: 3, name: 'BNI', archived: true);
    final active = _wallet(id: 3, name: 'BNI');
    final controller = _controller(
      MockClient((request) async {
        if (request.method == 'GET' && request.url.query.isNotEmpty) {
          return _walletList([archived]);
        }
        if (request.method == 'POST' &&
            request.url.path.endsWith('/wallets/3/unarchive')) {
          unarchiveRequests++;
          return _walletResponse(active);
        }
        if (request.method == 'GET') {
          return _walletList([active]);
        }
        throw StateError('Unexpected wallet request.');
      }),
    );
    addTearDown(controller.dispose);

    final wallet = await controller.ensureNamedWallet(
      name: 'BNI',
      type: 'bank',
    );

    expect(unarchiveRequests, 1);
    expect(wallet?.isArchived, isFalse);
  });

  test(
    'reports wallet creation failure and leaves no wallet selected',
    () async {
      final controller = _controller(
        MockClient((_) async => http.Response('offline', 503)),
      );
      addTearDown(controller.dispose);

      final wallet = await controller.ensureNamedWallet(
        name: 'SeaBank',
        type: 'bank',
      );

      expect(wallet, isNull);
      expect(controller.error, isNotNull);
      expect(controller.mutating, isFalse);
    },
  );
}

WalletController _controller(http.Client client) {
  return WalletController(
    repository: WalletRepository(
      apiClient: ApiClient(client: client),
      sessionTokenProvider: () => 'fake-session-for-tests',
    ),
  );
}

http.Response _walletList(List<Map<String, dynamic>> wallets) {
  return http.Response(
    jsonEncode({
      'data': {'wallets': wallets, 'total_balance': 0},
    }),
    200,
    headers: {'content-type': 'application/json'},
  );
}

http.Response _walletResponse(Map<String, dynamic> wallet) {
  return http.Response(
    jsonEncode({'data': wallet}),
    200,
    headers: {'content-type': 'application/json'},
  );
}

Map<String, dynamic> _wallet({
  required int id,
  required String name,
  bool archived = false,
}) {
  return {
    'id': id,
    'name': name,
    'type': name == 'DANA' ? 'e_wallet' : 'bank',
    'initial_balance': 0,
    'balance': 0,
    'icon': null,
    'color': null,
    'is_archived': archived,
  };
}
