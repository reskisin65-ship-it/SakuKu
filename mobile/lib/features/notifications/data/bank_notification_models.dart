import 'dart:convert';

import 'package:crypto/crypto.dart';

class BankNotificationSource {
  const BankNotificationSource({
    required this.id,
    required this.label,
    required this.packages,
  });

  final String id;
  final String label;
  final List<String> packages;
}

const bankNotificationSources = [
  BankNotificationSource(
    id: 'bni',
    label: 'BNI',
    packages: ['id.bni.wondr', 'src.com.bni'],
  ),
  BankNotificationSource(
    id: 'mandiri',
    label: 'Mandiri',
    packages: ['id.bmri.livin'],
  ),
  BankNotificationSource(
    id: 'seabank',
    label: 'SeaBank',
    packages: ['id.co.bankbkemobile.digitalbank'],
  ),
];

BankNotificationSource? bankNotificationSourceForPackage(String packageName) {
  for (final source in bankNotificationSources) {
    if (source.packages.contains(packageName)) {
      return source;
    }
  }
  return null;
}

BankNotificationSource? bankNotificationSourceForId(String id) {
  for (final source in bankNotificationSources) {
    if (source.id == id) {
      return source;
    }
  }
  return null;
}

class NotificationEvent {
  NotificationEvent({
    required this.packageName,
    required this.postTime,
    required this.title,
    required this.text,
    required this.subText,
    required this.bigText,
  });

  factory NotificationEvent.fromMap(Map<String, dynamic> map) {
    return NotificationEvent(
      packageName: map['packageName'] as String,
      postTime: map['postTime'] as int,
      title: map['title'] as String?,
      text: map['text'] as String?,
      subText: map['subText'] as String?,
      bigText: map['bigText'] as String?,
    );
  }

  final String packageName;
  final int postTime;
  final String? title;
  final String? text;
  final String? subText;
  final String? bigText;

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
    required this.postTime,
    required this.amount,
    required this.merchant,
    required this.suggestedCategoryName,
    required this.walletId,
  });

  factory BankNotificationCandidate.fromRow(Map<String, Object?> row) {
    final sourceId = row['source_id'] as String;
    return BankNotificationCandidate(
      sourceId: sourceId,
      postTime: row['post_time'] as int,
      amount: (row['amount'] as num).toDouble(),
      merchant: row['merchant'] as String?,
      suggestedCategoryName: row['suggested_category'] as String,
      walletId: row['wallet_id'] as int?,
    );
  }

  final String sourceId;
  final int postTime;
  final double amount;
  final String? merchant;
  final String suggestedCategoryName;
  final int? walletId;

  String get sourceName =>
      bankNotificationSourceForId(sourceId)?.label ?? sourceId;

  String get identity => '$sourceId|$postTime|${amount.toStringAsFixed(2)}';

  String get clientUuid {
    final digest = sha256.convert(utf8.encode(identity)).toString();
    return '${digest.substring(0, 8)}-${digest.substring(8, 12)}-'
        '${digest.substring(12, 16)}-${digest.substring(16, 20)}-'
        '${digest.substring(20, 32)}';
  }

  DateTime get transactionDate => DateTime.fromMillisecondsSinceEpoch(postTime);

  Map<String, Object?> toRow() {
    return {
      'identity': identity,
      'source_id': sourceId,
      'post_time': postTime,
      'amount': amount,
      'merchant': merchant,
      'suggested_category': suggestedCategoryName,
      'wallet_id': walletId,
    };
  }

  BankNotificationCandidate copyWith({int? walletId}) {
    return BankNotificationCandidate(
      sourceId: sourceId,
      postTime: postTime,
      amount: amount,
      merchant: merchant,
      suggestedCategoryName: suggestedCategoryName,
      walletId: walletId ?? this.walletId,
    );
  }
}
