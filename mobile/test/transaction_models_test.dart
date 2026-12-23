import 'package:flutter_test/flutter_test.dart';
import 'package:sakuku/core/config/api_config.dart';
import 'package:sakuku/features/transactions/data/transaction_models.dart';

void main() {
  test('receipt URLs use the configured API host', () {
    final item = TransactionItemModel.fromJson({
      'id': 1,
      'wallet_id': 2,
      'category_id': 3,
      'type': 'pengeluaran',
      'amount': 12000,
      'transaction_date': '2026-12-21T00:00:00+07:00',
      'receipt_url': 'http://localhost:8000/storage/receipts/1/receipt.jpg',
    });

    final configuredApi = Uri.parse(ApiConfig.baseUrl);
    final receipt = Uri.parse(item.receiptUrl!);
    expect(receipt.scheme, configuredApi.scheme);
    expect(receipt.authority, configuredApi.authority);
    expect(receipt.path, '/storage/receipts/1/receipt.jpg');
  });

  test('transfer directions match the wallet balance direction', () {
    final incoming = _transaction('transfer_masuk');
    final outgoing = _transaction('transfer_keluar');

    expect(incoming.isIncome, isTrue);
    expect(incoming.isExpense, isFalse);
    expect(incoming.isEditable, isFalse);
    expect(outgoing.isIncome, isFalse);
    expect(outgoing.isExpense, isTrue);
    expect(outgoing.isEditable, isFalse);
  });
}

TransactionItemModel _transaction(String type) {
  return TransactionItemModel.fromJson({
    'id': 1,
    'wallet_id': 2,
    'category_id': 3,
    'type': type,
    'amount': 12000,
    'transaction_date': '2026-12-21T00:00:00+07:00',
  });
}
