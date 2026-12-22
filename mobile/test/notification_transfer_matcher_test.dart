import 'package:flutter_test/flutter_test.dart';
import 'package:sakuku/features/notifications/data/bank_notification_models.dart';
import 'package:sakuku/features/notifications/data/notification_transfer_matcher.dart';

void main() {
  test('transaction UUID is stable and valid for the backend UUID rule', () {
    final candidate = _candidate(
      sourceId: 'fictional-bank',
      walletId: 1,
      amount: 20000,
      type: 'pengeluaran',
      postTime: 1000,
    );

    expect(candidate.clientUuid, notificationUuidFromSeed(candidate.identity));
    expect(
      candidate.clientUuid,
      matches(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-5[0-9a-f]{3}-[89ab][0-9a-f]{3}-'
          r'[0-9a-f]{12}$',
        ),
      ),
    );
  });

  test('pairs equal outgoing and incoming transactions in either order', () {
    final outgoing = _candidate(
      sourceId: 'fictional-bank',
      walletId: 1,
      amount: 20000,
      type: 'pengeluaran',
      postTime: 1000,
    );
    final incoming = _candidate(
      sourceId: 'fictional-wallet',
      walletId: 2,
      amount: 20000,
      type: 'pendapatan',
      postTime: 2000,
    );

    final pair = NotificationTransferMatcher.match(incoming, outgoing);

    expect(pair, isNotNull);
    expect(pair!.transfer.isTransfer, isTrue);
    expect(pair.transfer.walletId, 1);
    expect(pair.transfer.transferToWalletId, 2);
    expect(pair.transfer.transferAmount, 20000);
    expect(pair.transfer.adminFeeAmount, 0);
  });

  test('pairs a reasonable difference as transfer plus admin fee', () {
    final pair = NotificationTransferMatcher.match(
      _candidate(
        sourceId: 'fictional-bank',
        walletId: 1,
        amount: 21000,
        type: 'pengeluaran',
        postTime: 1000,
      ),
      _candidate(
        sourceId: 'fictional-wallet',
        walletId: 2,
        amount: 20000,
        type: 'pendapatan',
        postTime: 2000,
      ),
    );

    expect(pair?.transfer.transferAmount, 20000);
    expect(pair?.transfer.adminFeeAmount, 1000);
  });

  test('does not pair unreasonable amount differences or timing', () {
    final outgoing = _candidate(
      sourceId: 'fictional-bank',
      walletId: 1,
      amount: 100000,
      type: 'pengeluaran',
      postTime: 1000,
    );
    final incoming = _candidate(
      sourceId: 'fictional-wallet',
      walletId: 2,
      amount: 90000,
      type: 'pendapatan',
      postTime: 2000,
    );
    expect(NotificationTransferMatcher.match(outgoing, incoming), isNull);
    expect(
      NotificationTransferMatcher.match(
        outgoing,
        _candidate(
          sourceId: 'fictional-wallet',
          walletId: 2,
          amount: 100000,
          type: 'pendapatan',
          postTime: 400000,
        ),
      ),
      isNull,
    );
  });

  test('requires distinct selected sources and wallets', () {
    final outgoing = _candidate(
      sourceId: 'fictional-bank',
      walletId: 1,
      amount: 20000,
      type: 'pengeluaran',
      postTime: 1000,
    );

    expect(
      NotificationTransferMatcher.match(
        outgoing,
        _candidate(
          sourceId: 'fictional-wallet',
          walletId: 1,
          amount: 20000,
          type: 'pendapatan',
          postTime: 2000,
        ),
      ),
      isNull,
    );
    expect(
      NotificationTransferMatcher.match(
        outgoing,
        _candidate(
          sourceId: 'fictional-bank',
          walletId: 2,
          amount: 20000,
          type: 'pendapatan',
          postTime: 2000,
        ),
      ),
      isNull,
    );
  });
}

BankNotificationCandidate _candidate({
  required String sourceId,
  required int walletId,
  required double amount,
  required String type,
  required int postTime,
}) {
  return BankNotificationCandidate(
    sourceId: sourceId,
    sourceLabel: sourceId,
    postTime: postTime,
    transactionDate: DateTime(2026, 12, 22),
    amount: amount,
    merchant: null,
    suggestedCategoryName: 'Lainnya',
    transactionType: type,
    walletId: walletId,
  );
}
