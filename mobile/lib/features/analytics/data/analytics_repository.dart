// ignore_for_file: prefer_initializing_formals

import '../../../core/network/api_client.dart';
import 'analytics_models.dart';
import 'financial_insights_models.dart';

class AnalyticsRepository {
  AnalyticsRepository({
    required ApiClient apiClient,
    required String? Function() sessionTokenProvider,
  }) : _apiClient = apiClient,
       _sessionTokenProvider = sessionTokenProvider;

  final ApiClient _apiClient;
  final String? Function() _sessionTokenProvider;

  Future<MonthlyAnalyticsData> getMonthly({
    required int month,
    required int year,
  }) async {
    final response = await _apiClient.monthlyAnalytics(
      _token(),
      month: month,
      year: year,
    );
    final data = response['data'] as Map<String, dynamic>? ?? {};
    return MonthlyAnalyticsData.fromJson(data);
  }

  Future<FinancialInsightsData> getInsights({
    required int month,
    required int year,
  }) async {
    final response = await _apiClient.financialInsights(
      _token(),
      month: month,
      year: year,
    );
    final data = response['data'] as Map<String, dynamic>? ?? {};
    return FinancialInsightsData.fromJson(data);
  }

  Future<YearlyAnalyticsData> getYearly({required int year}) async {
    final response = await _apiClient.yearlyAnalytics(_token(), year: year);
    final data = response['data'] as Map<String, dynamic>? ?? {};
    return YearlyAnalyticsData.fromJson(data);
  }

  String _token() {
    final token = _sessionTokenProvider();
    if (token == null || token.isEmpty) {
      throw ApiException(401, 'Sesi tidak tersedia.');
    }
    return token;
  }
}
