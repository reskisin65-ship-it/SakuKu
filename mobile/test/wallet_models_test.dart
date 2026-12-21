import 'package:flutter_test/flutter_test.dart';
import 'package:sakuku/features/wallet/data/wallet_models.dart';

void main() {
  test('WalletListResult maps wallets and active total', () {
    final result = WalletListResult.fromJson({
      'data': {
        'wallets': [
          {
            'id': 1,
            'name': 'Tunai',
            'type': 'tunai',
            'initial_balance': 100,
            'balance': 130,
            'icon': null,
            'color': '#123456',
            'is_archived': false,
          },
        ],
        'total_balance': 130,
      },
    });

    expect(result.wallets, hasLength(1));
    expect(result.wallets.first.name, 'Tunai');
    expect(result.wallets.first.balance, 130);
    expect(result.totalBalance, 130);
  });

  test('WalletTransferResult maps both wallet balances', () {
    final result = WalletTransferResult.fromJson({
      'data': {
        'transfer_group_id': 'group-id',
        'from_wallet': {
          'id': 1,
          'name': 'Asal',
          'type': 'tunai',
          'initial_balance': 100,
          'balance': 70,
          'icon': null,
          'color': null,
          'is_archived': false,
        },
        'to_wallet': {
          'id': 2,
          'name': 'Tujuan',
          'type': 'bank',
          'initial_balance': 0,
          'balance': 30,
          'icon': null,
          'color': null,
          'is_archived': false,
        },
      },
    });

    expect(result.transferGroupId, 'group-id');
    expect(result.fromWallet.balance, 70);
    expect(result.toWallet.balance, 30);
  });
}
