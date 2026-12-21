import 'package:flutter_test/flutter_test.dart';
import 'package:sakuku/features/wallet/data/wallet_validators.dart';

void main() {
  test('wallet name is required', () {
    expect(WalletValidators.name(''), isNotNull);
    expect(WalletValidators.name('Tunai'), isNull);
  });

  test('initial balance rejects negative values', () {
    expect(WalletValidators.nonNegativeAmount('-1'), isNotNull);
    expect(WalletValidators.nonNegativeAmount('0'), isNull);
  });

  test('transfer amount must be greater than zero', () {
    expect(WalletValidators.positiveAmount('0'), isNotNull);
    expect(WalletValidators.positiveAmount('10.5'), isNull);
  });

  test('transfer wallets must be different', () {
    expect(WalletValidators.walletPair(1, 1), isNotNull);
    expect(WalletValidators.walletPair(1, 2), isNull);
  });
}
