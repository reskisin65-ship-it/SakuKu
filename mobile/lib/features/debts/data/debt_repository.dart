import '../../../core/network/api_client.dart';
import 'debt_models.dart';

class DebtRepository {
  DebtRepository({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  Future<DebtListResponse> fetchDebts(
    String token, {
    String? type,
    String? status,
  }) async {
    final response = await _apiClient.debts(token, type: type, status: status);
    final data = (response['data'] as Map<String, dynamic>?) ?? const {};
    final rawSummary = (data['summary'] as Map<String, dynamic>?) ?? const {};
    final rawList = data['debts'];
    final list = rawList is List
        ? rawList.whereType<Map<String, dynamic>>().map(DebtItem.fromJson).toList()
        : const <DebtItem>[];

    return DebtListResponse(
      summary: DebtSummary.fromJson(rawSummary),
      debts: list,
    );
  }

  Future<DebtItem> createDebt(
    String token, {
    required String type,
    required String personName,
    required double amount,
    String? dueDate,
    String? note,
  }) async {
    final response = await _apiClient.createDebt(token, {
      'type': type,
      'person_name': personName,
      'amount': amount,
      if (dueDate != null && dueDate.isNotEmpty) 'due_date': dueDate,
      if (note != null && note.isNotEmpty) 'note': note,
    });
    final data = (response['data'] as Map<String, dynamic>?) ?? const {};
    return DebtItem.fromJson((data['debt'] as Map<String, dynamic>?) ?? const {});
  }

  Future<DebtItem> updateDebt(
    String token,
    int debtId, {
    required String type,
    required String personName,
    required double amount,
    String? dueDate,
    String? note,
  }) async {
    final response = await _apiClient.updateDebt(token, debtId, {
      'type': type,
      'person_name': personName,
      'amount': amount,
      'due_date': dueDate,
      'note': note,
    });
    final data = (response['data'] as Map<String, dynamic>?) ?? const {};
    return DebtItem.fromJson((data['debt'] as Map<String, dynamic>?) ?? const {});
  }

  Future<void> deleteDebt(String token, int debtId) async {
    await _apiClient.deleteDebt(token, debtId);
  }

  Future<DebtItem> payInstallment(
    String token,
    int debtId, {
    required double amount,
    String? paymentDate,
    String? note,
  }) async {
    final response = await _apiClient.payDebtInstallment(token, debtId, {
      'amount': amount,
      if (paymentDate != null && paymentDate.isNotEmpty) 'payment_date': paymentDate,
      if (note != null && note.isNotEmpty) 'note': note,
    });
    final data = (response['data'] as Map<String, dynamic>?) ?? const {};
    return DebtItem.fromJson((data['debt'] as Map<String, dynamic>?) ?? const {});
  }

  Future<DebtItem> settleDebt(String token, int debtId) async {
    final response = await _apiClient.settleDebt(token, debtId);
    final data = (response['data'] as Map<String, dynamic>?) ?? const {};
    return DebtItem.fromJson((data['debt'] as Map<String, dynamic>?) ?? const {});
  }
}
