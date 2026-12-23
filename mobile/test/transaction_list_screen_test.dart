import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuku/core/network/api_client.dart';
import 'package:sakuku/features/transactions/data/transaction_repository.dart';
import 'package:sakuku/features/transactions/presentation/transaction_list_screen.dart';
import 'package:sakuku/features/wallet/data/wallet_models.dart';

void main() {
  testWidgets('editing a history item opens a prefilled form and updates it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    String? updatedBody;
    final client = ApiClient(
      baseUrl: 'https://api.sakuku.test/api/v1',
      client: MockClient((request) async {
        if (request.method == 'GET' &&
            request.url.path == '/api/v1/transactions') {
          return _jsonResponse({
            'transactions': [
              _transactionJson(),
              _transactionJson(
                type: 'transfer_masuk',
                id: 42,
                withReceipt: true,
              ),
              _transactionJson(type: 'transfer_keluar', id: 43),
            ],
          });
        }
        if (request.method == 'GET' &&
            request.url.path == '/api/v1/categories') {
          return _jsonResponse({
            'categories': [
              {'id': 3, 'name': 'Makanan', 'type': 'pengeluaran'},
            ],
          });
        }
        if (request.method == 'POST' &&
            request.url.path == '/api/v1/transactions/41') {
          updatedBody = request.body;
          return _jsonResponse({'transaction': _transactionJson()});
        }
        throw StateError(
          'Unexpected request: ${request.method} ${request.url}',
        );
      }),
    );
    final repository = TransactionRepository(
      apiClient: client,
      sessionTokenProvider: () => 'session-token',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: TransactionListScreen(
          repository: repository,
          wallets: [
            WalletModel(
              id: 2,
              name: 'Tunai',
              type: 'cash',
              initialBalance: 100000,
              balance: 88000,
              icon: null,
              color: null,
              isArchived: false,
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pengeluaran · Makanan'), findsOneWidget);
    expect(find.text('Transfer masuk'), findsOneWidget);
    expect(find.text('Transfer keluar'), findsOneWidget);
    expect(find.text('+Rp12.000'), findsOneWidget);
    expect(find.text('-Rp12.000'), findsNWidgets(2));
    expect(find.byTooltip('Lihat Struk'), findsOneWidget);
    expect(find.byTooltip('Edit'), findsOneWidget);
    final incomingCard = find
        .ancestor(of: find.text('Transfer masuk'), matching: find.byType(Card))
        .first;
    final incomingArrow = tester.widget<Icon>(
      find
          .descendant(
            of: incomingCard,
            matching: find.byIcon(Icons.arrow_downward_rounded),
          )
          .first,
    );
    expect(incomingArrow.color, const Color(0xFF0B875B));
    final dateLabel = tester.widget<Text>(find.textContaining('Tunai ·').first);
    expect(dateLabel.maxLines, 1);
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Transaksi'), findsOneWidget);
    final amountField = tester.widget<TextFormField>(
      find.byType(TextFormField).first,
    );
    expect(amountField.controller!.text, '12000');

    await tester.ensureVisible(find.text('Simpan Perubahan'));
    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();

    expect(updatedBody, contains('name="type"\r\n\r\npengeluaran'));
    expect(updatedBody, contains('name="wallet_id"\r\n\r\n2'));
    expect(updatedBody, contains('name="category_id"\r\n\r\n3'));
    expect(updatedBody, contains('name="amount"\r\n\r\n12000.00'));
    expect(updatedBody, contains('name="note"\r\n\r\nMakan siang'));
    expect(tester.takeException(), isNull);
  });
}

http.Response _jsonResponse(Map<String, dynamic> data) {
  return http.Response(
    jsonEncode({
      'success': true,
      'message': 'Permintaan berhasil.',
      'data': data,
    }),
    200,
    headers: {'content-type': 'application/json'},
  );
}

Map<String, dynamic> _transactionJson({
  String type = 'pengeluaran',
  int id = 41,
  bool withReceipt = false,
}) {
  return {
    'id': id,
    'type': type,
    'amount': 12000,
    'transaction_date': '2026-12-21T00:00:00+07:00',
    'note': 'Makan siang',
    'receipt_url': withReceipt
        ? 'http://localhost:8000/storage/receipts/1/receipt.jpg'
        : null,
    'wallet_id': 2,
    'category_id': 3,
    'wallet': {'name': 'Tunai'},
    'category': type == 'pengeluaran' ? {'name': 'Makanan'} : null,
  };
}
