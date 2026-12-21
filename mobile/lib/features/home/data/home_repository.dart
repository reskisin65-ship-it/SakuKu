// ignore_for_file: prefer_initializing_formals

import '../../../core/network/api_client.dart';
import 'home_models.dart';

class HomeRepository {
  HomeRepository({
    required ApiClient apiClient,
    required String? Function() sessionTokenProvider,
  }) : _apiClient = apiClient,
       _sessionTokenProvider = sessionTokenProvider;

  final ApiClient _apiClient;
  final String? Function() _sessionTokenProvider;

  Future<HomeModel> load(int month, int year) async {
    return HomeModel.fromJson(await _apiClient.home(_token(), month, year));
  }

  String _token() {
    final token = _sessionTokenProvider();
    if (token == null || token.isEmpty) {
      throw ApiException(401, 'Sesi tidak tersedia.');
    }
    return token;
  }
}
