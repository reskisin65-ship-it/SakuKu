import '../../../core/config/api_config.dart';

int _toInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

double _toDouble(dynamic value, [double fallback = 0]) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

class TransactionCategoryOption {
  const TransactionCategoryOption({
    required this.id,
    required this.name,
    required this.type,
    this.icon,
  });

  final int id;
  final String name;
  final String type;
  final String? icon;

  factory TransactionCategoryOption.fromJson(Map<String, dynamic> json) {
    return TransactionCategoryOption(
      id: _toInt(json['id']),
      name: (json['name'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      icon: json['icon']?.toString(),
    );
  }
}

class TransactionItemModel {
  const TransactionItemModel({
    required this.id,
    required this.walletId,
    required this.categoryId,
    required this.type,
    required this.amount,
    required this.transactionDate,
    this.note,
    this.receiptPath,
    this.receiptUrl,
    this.source = 'manual',
    this.walletName,
    this.categoryName,
    this.categoryIcon,
  });

  final int id;
  final int walletId;
  final int categoryId;
  final String type;
  final double amount;
  final DateTime transactionDate;
  final String? note;
  final String? receiptPath;
  final String? receiptUrl;
  final String source;
  final String? walletName;
  final String? categoryName;
  final String? categoryIcon;

  bool get isIncome => type == 'pendapatan' || type == 'transfer_masuk';
  bool get isExpense => type == 'pengeluaran' || type == 'transfer_keluar';
  bool get isEditable => type == 'pendapatan' || type == 'pengeluaran';
  bool get hasReceipt => receiptUrl != null && receiptUrl!.isNotEmpty;

  factory TransactionItemModel.fromJson(Map<String, dynamic> json) {
    final wallet = json['wallet'] is Map<String, dynamic>
        ? json['wallet'] as Map<String, dynamic>
        : null;
    final category = json['category'] is Map<String, dynamic>
        ? json['category'] as Map<String, dynamic>
        : null;

    return TransactionItemModel(
      id: _toInt(json['id']),
      walletId: _toInt(json['wallet_id']),
      categoryId: _toInt(json['category_id']),
      type: (json['type'] ?? 'pengeluaran').toString(),
      amount: _toDouble(json['amount']),
      transactionDate:
          DateTime.tryParse((json['transaction_date'] ?? '').toString()) ??
          DateTime.now(),
      note: json['note']?.toString(),
      receiptPath: json['receipt_path']?.toString(),
      receiptUrl: _resolveReceiptUrl(json['receipt_url']?.toString()),
      source: (json['source'] ?? 'manual').toString(),
            walletName: (json['wallet_name'] ?? wallet?['name'])?.toString(),
      categoryName: (json['category_name'] ?? category?['name'])?.toString(),
      categoryIcon: category?['icon']?.toString(),
    );
  }
}

String? _resolveReceiptUrl(String? value) {
  if (value == null || value.isEmpty) return value;

  final receiptUri = Uri.parse(value);
  final apiUri = Uri.parse(ApiConfig.baseUrl);
  return apiUri
      .replace(
        path: receiptUri.path,
        query: receiptUri.hasQuery ? receiptUri.query : null,
        fragment: receiptUri.hasFragment ? receiptUri.fragment : null,
      )
      .toString();
}
