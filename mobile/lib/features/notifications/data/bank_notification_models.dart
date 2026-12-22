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

  String get sourceName => sourceLabel;

  String get identity => '$sourceId|$postTime|${amount.toStringAsFixed(2)}';

  String get clientUuid {
    final digest = sha256.convert(utf8.encode(identity)).toString();
    return '${digest.substring(0, 8)}-${digest.substring(8, 12)}-'
        '${digest.substring(12, 16)}-${digest.substring(16, 20)}-'
        '${digest.substring(20, 32)}';
  }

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
    };
  }

  BankNotificationCandidate copyWith({int? walletId}) {
    return BankNotificationCandidate(
      sourceId: sourceId,
      sourceLabel: sourceLabel,
      postTime: postTime,
      transactionDate: transactionDate,
      amount: amount,
      merchant: merchant,
      suggestedCategoryName: suggestedCategoryName,
      transactionType: transactionType,
      walletId: walletId ?? this.walletId,
    );
  }
}
