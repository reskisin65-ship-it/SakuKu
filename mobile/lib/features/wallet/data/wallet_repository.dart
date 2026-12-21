// ignore_for_file: prefer_initializing_formals

import '../../../core/network/api_client.dart';
import 'wallet_models.dart';

class WalletRepository {
  WalletRepository({
    required ApiClient apiClient,
    required String? Function() sessionTokenProvider,
  }) : _apiClient = apiClient,
       _sessionTokenProvider = sessionTokenProvider;

  final ApiClient _apiClient;
  final String? Function() _sessionTokenProvider;

  Future<WalletListResult> list({bool includeArchived = false}) async {
    return WalletListResult.fromJson(
      await _apiClient.wallets(_token(), includeArchived: includeArchived),
    );
  }

  Future<WalletModel> create(Map<String, dynamic> body) async {
    final response = await _apiClient.createWallet(_token(), body);
    return WalletModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<WalletModel> update(int walletId, Map<String, dynamic> body) async {
    final response = await _apiClient.updateWallet(_token(), walletId, body);
    return WalletModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> delete(int walletId) async {
    return _apiClient.deleteWallet(_token(), walletId);
  }

  Future<WalletModel> archive(int walletId) async {
    final response = await _apiClient.archiveWallet(_token(), walletId);
    return WalletModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<WalletModel> unarchive(int walletId) async {
    final response = await _apiClient.unarchiveWallet(_token(), walletId);
    return WalletModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<WalletTransferResult> transfer(Map<String, dynamic> body) async {
    return WalletTransferResult.fromJson(
      await _apiClient.transfer(_token(), body),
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
