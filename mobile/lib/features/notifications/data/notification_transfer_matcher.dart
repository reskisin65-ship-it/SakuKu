import 'bank_notification_models.dart';

class NotificationTransferPair {
  const NotificationTransferPair({
    required this.transfer,
    required this.outgoing,
    required this.incoming,
  });

  final BankNotificationCandidate transfer;
  final BankNotificationCandidate outgoing;
  final BankNotificationCandidate incoming;
}

class NotificationTransferMatcher {
  const NotificationTransferMatcher._();

  static const pairingWindow = Duration(minutes: 5);
  static const maximumAdminFee = 5000.0;
  static const maximumAdminFeeRate = 0.05;

  static NotificationTransferPair? match(
    BankNotificationCandidate first,
    BankNotificationCandidate second,
  ) {
    if (first.walletId == null ||
        second.walletId == null ||
        first.walletId == second.walletId ||
        first.sourceId == second.sourceId ||
        first.isTransfer ||
        second.isTransfer) {
      return null;
    }
    final timeDifference = (first.postTime - second.postTime).abs();
    if (timeDifference > pairingWindow.inMilliseconds) {
      return null;
    }

    final BankNotificationCandidate outgoing;
    final BankNotificationCandidate incoming;
    if (first.transactionType == 'pengeluaran' &&
        second.transactionType == 'pendapatan') {
      outgoing = first;
      incoming = second;
    } else if (second.transactionType == 'pengeluaran' &&
        first.transactionType == 'pendapatan') {
      outgoing = second;
      incoming = first;
    } else {
      return null;
    }
    if (outgoing.amount < incoming.amount) {
      return null;
    }

    final fee = outgoing.amount - incoming.amount;
    if (fee > 0 &&
        (fee > maximumAdminFee ||
            fee / incoming.amount > maximumAdminFeeRate)) {
      return null;
    }
    final firstEvent = first.postTime <= second.postTime ? first : second;
    final transfer = outgoing.copyWith(
      transactionType: 'transfer',
      transferToWalletId: incoming.walletId,
      transferToWalletName: incoming.sourceName,
      transferAmount: incoming.amount,
      adminFeeAmount: fee,
      pairedIdentity: incoming.identity,
      autoRecord: firstEvent.autoRecord,
      clearHoldUntil: true,
    );
    return NotificationTransferPair(
      transfer: transfer,
      outgoing: outgoing,
      incoming: incoming,
    );
  }
}
