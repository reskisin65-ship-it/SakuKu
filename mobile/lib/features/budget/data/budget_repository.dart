// ignore_for_file: prefer_initializing_formals

import '../../../core/network/api_client.dart';
import 'budget_models.dart';

class BudgetRepository {
  BudgetRepository({
    required ApiClient apiClient,
    required String? Function() sessionTokenProvider,
  }) : _apiClient = apiClient,
       _sessionTokenProvider = sessionTokenProvider;

  final ApiClient _apiClient;
  final String? Function() _sessionTokenProvider;

  Future<BudgetListResult> list(int month, int year) async {
    return BudgetListResult.fromJson(
      await _apiClient.budgets(_token(), month, year),
    );
  }

  Future<BudgetModel> create(Map<String, dynamic> body) async {
    final response = await _apiClient.createBudget(_token(), body);
    return BudgetModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<BudgetModel> update(int budgetId, double amountLimit) async {
    final response = await _apiClient.updateBudget(_token(), budgetId, {
      'amount_limit': amountLimit,
    });
    return BudgetModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<void> delete(int budgetId) async {
    await _apiClient.deleteBudget(_token(), budgetId);
  }

  Future<CategoryListResult> categories({String type = 'pengeluaran'}) async {
    return CategoryListResult.fromJson(
      await _apiClient.categories(_token(), type),
    );
  }

  String _token() {
    final token = _sessionTokenProvider();
    if (token == null || token.isEmpty) {
      throw ApiException(401, 'Sesi tidak tersedia.');
    }
    return token;
  }
}
