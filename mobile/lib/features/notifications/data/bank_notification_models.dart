import 'dart:convert';

import 'package:crypto/crypto.dart';

enum NotificationSourceKind { bank, eWallet, custom }

class NotificationSource {
  const NotificationSource({
    required this.id,
    required this.label,
    required this.packages,
    required this.kind,
  });

  final String id;
  final String label;
  final List<String> packages;
  final NotificationSourceKind kind;
}

const notificationSourcePresets = [
  NotificationSource(
    id: 'bca',
    label: 'BCA',
    packages: ['com.bca'],
    kind: NotificationSourceKind.bank,
  ),
  NotificationSource(
    id: 'bri',
    label: 'BRI',
    packages: ['id.co.bri.brimo'],
    kind: NotificationSourceKind.bank,
  ),
  NotificationSource(
    id: 'bni',
    label: 'BNI',
    packages: ['id.bni.wondr', 'src.com.bni'],
    kind: NotificationSourceKind.bank,
  ),
  NotificationSource(
    id: 'mandiri',
    label: 'Mandiri',
    packages: ['id.bmri.livin'],
    kind: NotificationSourceKind.bank,
  ),
  NotificationSource(
    id: 'seabank',
    label: 'SeaBank',
    packages: ['id.co.bankbkemobile.digitalbank'],
    kind: NotificationSourceKind.bank,
  ),
  NotificationSource(
    id: 'jago',
    label: 'Jago',
    packages: ['com.jago.digitalBanking'],
    kind: NotificationSourceKind.bank,
  ),
  NotificationSource(
    id: 'blu',
    label: 'blu',
    packages: ['com.bcadigital.blu'],
    kind: NotificationSourceKind.bank,
  ),
  NotificationSource(
    id: 'permata',
    label: 'Permata',
    packages: ['net.myinfosys.PermataMobileX'],
    kind: NotificationSourceKind.bank,
  ),
  NotificationSource(
    id: 'cimb',
    label: 'CIMB Niaga',
    packages: ['id.co.cimbniaga.mobile.android'],
    kind: NotificationSourceKind.bank,
  ),
  NotificationSource(
    id: 'danamon',
    label: 'Danamon',
    packages: ['com.dbank.mobile'],
    kind: NotificationSourceKind.bank,
  ),
  NotificationSource(
    id: 'btn',
    label: 'BTN',
    packages: ['id.co.btn.mobilebanking.android'],
    kind: NotificationSourceKind.bank,
  ),
  NotificationSource(
    id: 'bsi',
    label: 'BSI',
    packages: ['co.id.bankbsi.superapp'],
    kind: NotificationSourceKind.bank,
  ),
  NotificationSource(
    id: 'dana',
    label: 'DANA',
    packages: ['id.dana'],
    kind: NotificationSourceKind.eWallet,
  ),
  NotificationSource(
    id: 'ovo',
    label: 'OVO',
    packages: ['ovo.id'],
    kind: NotificationSourceKind.eWallet,
  ),
  NotificationSource(
    id: 'gopay',
    label: 'GoPay',
    packages: ['com.gojek.gopay'],
    kind: NotificationSourceKind.eWallet,
  ),
  NotificationSource(
    id: 'shopeepay',
    label: 'ShopeePay',
    packages: ['com.shopeepay.id'],
    kind: NotificationSourceKind.eWallet,
  ),
  NotificationSource(
    id: 'linkaja',
    label: 'LinkAja',
    packages: ['com.telkom.mwallet'],
    kind: NotificationSourceKind.eWallet,
  ),
];

NotificationSource? notificationSourcePresetForPackage(String packageName) {
  for (final source in notificationSourcePresets) {
    if (source.packages.contains(packageName)) {
      return source;
    }
  }
  return null;
}

NotificationSource? notificationSourcePresetForId(String id) {
  for (final source in notificationSourcePresets) {
    if (source.id == id) {
      return source;
    }
  }
  return null;
}

List<String> notificationPackagesForSelections(
  Map<String, int> sourceWalletIds,
) {
  final packages = <String>{};
  for (final source in notificationSourcePresets) {
    if (sourceWalletIds.containsKey(source.id)) {
      packages.addAll(source.packages);
    }
  }
  for (final sourceId in sourceWalletIds.keys) {
    if (notificationSourcePresetForId(sourceId) == null) {
      packages.add(sourceId);
    }
  }
  return packages.toList();
}

class NotificationEvent {
  NotificationEvent({
    required this.packageName,
    required this.postTime,
    required this.title,
    required this.text,
    required this.subText,
    required this.bigText,
    this.sourceLabel,
  });

  factory NotificationEvent.fromMap(Map<String, dynamic> map) {
    return NotificationEvent(
      packageName: map['packageName'] as String,
      postTime: map['postTime'] as int,
      title: map['title'] as String?,
      text: map['text'] as String?,
      subText: map['subText'] as String?,
      bigText: map['bigText'] as String?,
      sourceLabel: map['sourceLabel'] as String?,
    );
  }

  final String packageName;
  final int postTime;
  final String? title;
  final String? text;
  final String? subText;
  final String? bigText;
  final String? sourceLabel;

  String get combinedText => [
    title,
    text,
    subText,
    bigText,
  ].whereType<String>().where((value) => value.trim().isNotEmpty).join(' ');
}

class BankNotificationCandidate {
  BankNotificationCandidate({
    required this.sourceId,
    required this.sourceLabel,
    required this.postTime,
    required this.transactionDate,
    required this.amount,
    required this.merchant,
    required this.suggestedCategoryName,
    required this.transactionType,
    required this.walletId,
    this.categoryId,
    this.transferToWalletId,
    this.transferToWalletName,
    this.transferAmount,
    this.adminFeeAmount = 0,
    this.pairedIdentity,
    this.holdUntilMilliseconds,
    this.notificationSent = false,
    this.autoRecord = false,
  });

  factory BankNotificationCandidate.fromRow(Map<String, Object?> row) {
    final sourceId = row['source_id'] as String;
    final storedSourceLabel = row['source_label'] as String?;
    return BankNotificationCandidate(
      sourceId: sourceId,
      sourceLabel: storedSourceLabel == null || storedSourceLabel.isEmpty
          ? notificationSourcePresetForId(sourceId)?.label ?? sourceId
          : storedSourceLabel,
      postTime: row['post_time'] as int,
      transactionDate: DateTime.fromMillisecondsSinceEpoch(
        row['transaction_date'] as int? ?? row['post_time'] as int,
      ),
      amount: (row['amount'] as num).toDouble(),
      merchant: row['merchant'] as String?,
      suggestedCategoryName: row['suggested_category'] as String,
      transactionType: row['transaction_type'] as String? ?? 'pengeluaran',
      walletId: row['wallet_id'] as int?,
      categoryId: row['category_id'] as int?,
      transferToWalletId: row['transfer_to_wallet_id'] as int?,
      transferToWalletName: row['transfer_to_wallet_name'] as String?,
      transferAmount: (row['transfer_amount'] as num?)?.toDouble(),
      adminFeeAmount: (row['admin_fee_amount'] as num?)?.toDouble() ?? 0,
      pairedIdentity: row['paired_identity'] as String?,
      holdUntilMilliseconds: row['hold_until'] as int?,
      notificationSent: row['notification_sent'] == 1,
      autoRecord: row['auto_record'] == 1,
    );
  }

  final String sourceId;
  final String sourceLabel;
  final int postTime;
  final DateTime transactionDate;
  final double amount;
  final String? merchant;
  final String suggestedCategoryName;
  final String transactionType;
  final int? walletId;
  final int? categoryId;
  final int? transferToWalletId;
  final String? transferToWalletName;
  final double? transferAmount;
  final double adminFeeAmount;
  final String? pairedIdentity;
  final int? holdUntilMilliseconds;
  final bool notificationSent;
  final bool autoRecord;

  String get sourceName => sourceLabel;
  bool get isTransfer => transactionType == 'transfer';
  int get notificationId => notificationIdForIdentity(identity);

  String get identity => '$sourceId|$postTime|${amount.toStringAsFixed(2)}';

  String get clientUuid => notificationUuidFromSeed(identity);

  Map<String, Object?> toRow() {
    return {
      'identity': identity,
      'source_id': sourceId,
      'source_label': sourceLabel,
      'post_time': postTime,
      'transaction_date': transactionDate.millisecondsSinceEpoch,
      'amount': amount,
      'merchant': merchant,
      'suggested_category': suggestedCategoryName,
      'transaction_type': transactionType,
      'wallet_id': walletId,
      'category_id': categoryId,
      'transfer_to_wallet_id': transferToWalletId,
      'transfer_to_wallet_name': transferToWalletName,
      'transfer_amount': transferAmount,
      'admin_fee_amount': adminFeeAmount,
      'paired_identity': pairedIdentity,
      'hold_until': holdUntilMilliseconds,
      'notification_sent': notificationSent ? 1 : 0,
      'auto_record': autoRecord ? 1 : 0,
    };
  }

  BankNotificationCandidate copyWith({
    int? walletId,
    int? categoryId,
    String? transactionType,
    int? transferToWalletId,
    String? transferToWalletName,
    double? transferAmount,
    double? adminFeeAmount,
    String? pairedIdentity,
    int? holdUntilMilliseconds,
    bool? notificationSent,
    bool? autoRecord,
    bool clearHoldUntil = false,
  }) {
    return BankNotificationCandidate(
      sourceId: sourceId,
      sourceLabel: sourceLabel,
      postTime: postTime,
      transactionDate: transactionDate,
      amount: amount,
      merchant: merchant,
      suggestedCategoryName: suggestedCategoryName,
      transactionType: transactionType ?? this.transactionType,
      walletId: walletId ?? this.walletId,
      categoryId: categoryId ?? this.categoryId,
      transferToWalletId: transferToWalletId ?? this.transferToWalletId,
      transferToWalletName: transferToWalletName ?? this.transferToWalletName,
      transferAmount: transferAmount ?? this.transferAmount,
      adminFeeAmount: adminFeeAmount ?? this.adminFeeAmount,
      pairedIdentity: pairedIdentity ?? this.pairedIdentity,
      holdUntilMilliseconds: clearHoldUntil
          ? null
          : holdUntilMilliseconds ?? this.holdUntilMilliseconds,
      notificationSent: notificationSent ?? this.notificationSent,
      autoRecord: autoRecord ?? this.autoRecord,
    );
  }
}

int notificationIdForIdentity(String identity) {
  final digest = sha256.convert(utf8.encode(identity)).toString();
  return int.parse(digest.substring(0, 7), radix: 16);
}

String notificationFeeUuid(BankNotificationCandidate candidate) =>
    notificationUuidFromSeed('${candidate.clientUuid}:fee');

String notificationUuidFromSeed(String seed) {
  final digest = sha256.convert(utf8.encode(seed)).toString();
  final variant = ((int.parse(digest[16], radix: 16) & 0x3) | 0x8)
      .toRadixString(16);
  final value =
      '${digest.substring(0, 12)}5${digest.substring(13, 16)}$variant'
      '${digest.substring(17, 32)}';
  return '${value.substring(0, 8)}-${value.substring(8, 12)}-'
      '${value.substring(12, 16)}-${value.substring(16, 20)}-'
      '${value.substring(20, 32)}';
}
