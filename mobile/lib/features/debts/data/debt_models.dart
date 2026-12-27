class DebtPaymentItem {
  const DebtPaymentItem({
    required this.id,
    required this.amount,
    this.paymentDate,
    this.note,
  });

  final int id;
  final double amount;
  final String? paymentDate;
  final String? note;

  factory DebtPaymentItem.fromJson(Map<String, dynamic> json) {
    return DebtPaymentItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      paymentDate: json['payment_date'] as String?,
      note: json['note'] as String?,
    );
  }
}

class DebtItem {
  const DebtItem({
    required this.id,
    required this.type,
    required this.personName,
    required this.amount,
    required this.paidAmount,
    required this.remainingAmount,
    required this.status,
    this.dueDate,
    this.note,
    this.payments = const [],
  });

  final int id;
  final String type; // 'utang' atau 'piutang'
  final String personName;
  final double amount;
  final double paidAmount;
  final double remainingAmount;
  final String status; // 'belum_lunas', 'cicilan', 'lunas'
  final String? dueDate;
  final String? note;
  final List<DebtPaymentItem> payments;

  bool get isUtang => type == 'utang';
  bool get isLunas => status == 'lunas' || remainingAmount <= 0;
  double get progress => amount <= 0 ? 0 : (paidAmount / amount).clamp(0.0, 1.0);

  String get statusLabel => switch (status) {
    'lunas' => 'Lunas',
    'cicilan' => 'Cicilan',
    _ => 'Belum Lunas',
  };

  factory DebtItem.fromJson(Map<String, dynamic> json) {
    final rawPayments = json['payments'];
    final payments = rawPayments is List
        ? rawPayments
              .whereType<Map<String, dynamic>>()
              .map(DebtPaymentItem.fromJson)
              .toList()
        : const <DebtPaymentItem>[];

    final amount = (json['amount'] as num?)?.toDouble() ?? 0;
    final paidAmount = (json['paid_amount'] as num?)?.toDouble() ?? 0;
    final remaining = json['remaining_amount'] != null
        ? (json['remaining_amount'] as num).toDouble()
        : (amount - paidAmount).clamp(0.0, double.infinity);

    return DebtItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      type: (json['type'] as String?) ?? 'utang',
      personName: (json['person_name'] as String?) ?? '',
      amount: amount,
      paidAmount: paidAmount,
      remainingAmount: remaining,
      status: (json['status'] as String?) ?? 'belum_lunas',
      dueDate: json['due_date'] as String?,
      note: json['note'] as String?,
      payments: payments,
    );
  }
}

class DebtSummary {
  const DebtSummary({
    this.totalUtang = 0,
    this.sisaUtang = 0,
    this.totalPiutang = 0,
    this.sisaPiutang = 0,
  });

  final double totalUtang;
  final double sisaUtang;
  final double totalPiutang;
  final double sisaPiutang;

  factory DebtSummary.fromJson(Map<String, dynamic> json) {
    return DebtSummary(
      totalUtang: (json['total_utang'] as num?)?.toDouble() ?? 0,
      sisaUtang: (json['sisa_utang'] as num?)?.toDouble() ?? 0,
      totalPiutang: (json['total_piutang'] as num?)?.toDouble() ?? 0,
      sisaPiutang: (json['sisa_piutang'] as num?)?.toDouble() ?? 0,
    );
  }
}

class DebtListResponse {
  const DebtListResponse({
    required this.summary,
    required this.debts,
  });

  final DebtSummary summary;
  final List<DebtItem> debts;
}
