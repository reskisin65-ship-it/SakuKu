// ignore_for_file: prefer_initializing_formals

import '../../../core/network/api_client.dart';
import 'transaction_models.dart';

class TransactionRepository {
  TransactionRepository({
    required ApiClient apiClient,
    required String? Function() sessionTokenProvider,
  }) : _apiClient = apiClient,
       _sessionTokenProvider = sessionTokenProvider;

  final ApiClient _apiClient;
  final String? Function() _sessionTokenProvider;

  Future<List<String>> getTags(int id) async {
    final res = await _apiClient.tagsGet('/transactions/$id/tags', _token());
    return (res['data']['tags'] as List).cast<String>();
  }

  Future<void> saveTags(int id, List<String> tags) =>
      _apiClient.tagsSave(id, tags, _token());

  /// Mengambil daftar kategori aktif sesuai jenis ('pendapatan' atau 'pengeluaran')
  Future<List<TransactionCategoryOption>> getCategories(String type) async {
    final response = await _apiClient.transactionCategories(_token(), type: type);
    final data = response['data'] as Map<String, dynamic>? ?? {};
    final list = data['categories'] as List<dynamic>? ?? [];

    final result = <TransactionCategoryOption>[];
    for (final item in list) {
      if (item is Map<String, dynamic>) {
        result.add(TransactionCategoryOption.fromJson(item));
      }
    }
    return result;
  }

  /// Mengambil daftar transaksi terbaru milik pengguna
    Future<List<TransactionItemModel>> list({
    String? type,
    Map<String, String> filters = const {},
  }) async {
    final response = await _apiClient.transactions(
      _token(),
      type: type,
      filters: filters,
    );

    final data = response['data'] as Map<String, dynamic>? ?? {};
    final list = data['transactions'] as List<dynamic>? ?? [];

    final result = <TransactionItemModel>[];
    for (final item in list) {
      if (item is Map<String, dynamic>) {
        result.add(TransactionItemModel.fromJson(item));
      }
    }
    return result;
  }

  /// Menyimpan transaksi pendapatan (F06) atau pengeluaran + foto struk (F07)
  Future<TransactionItemModel> create({
    required String type,
    required int walletId,
    required int categoryId,
    required double amount,
    required DateTime transactionDate,
    String? note,
    String? receiptFilePath,
    String? clientUuid,
  }) async {
    final fields = <String, String>{
      if (clientUuid != null) 'client_uuid': clientUuid,
      'type': type,
      'wallet_id': walletId.toString(),
      'category_id': categoryId.toString(),
      'amount': amount.toStringAsFixed(2),
      'transaction_date': transactionDate.toIso8601String(),
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
    };

    final response = await _apiClient.createTransaction(
      _token(),
      fields: fields,
      receiptFilePath: type == 'pengeluaran' ? receiptFilePath : null,
    );

    final data = response['data'] as Map<String, dynamic>;
    return TransactionItemModel.fromJson(
      data['transaction'] as Map<String, dynamic>,
    );
  }

  /// Memperbarui transaksi yang sudah ada (F06 & F07)
  Future<TransactionItemModel> update(
    int transactionId, {
    required String type,
    required int walletId,
    required int categoryId,
    required double amount,
    required DateTime transactionDate,
    String? note,
    String? receiptFilePath,
    bool removeReceipt = false,
  }) async {
    final fields = <String, String>{
      'type': type,
      'wallet_id': walletId.toString(),
      'category_id': categoryId.toString(),
      'amount': amount.toStringAsFixed(2),
      'transaction_date': transactionDate.toIso8601String(),
      'note': note?.trim() ?? '',
      if (removeReceipt) 'remove_receipt': '1',
    };

    final response = await _apiClient.updateTransaction(
      _token(),
      transactionId,
      fields: fields,
      receiptFilePath: type == 'pengeluaran' ? receiptFilePath : null,
    );

    final data = response['data'] as Map<String, dynamic>;
    return TransactionItemModel.fromJson(
      data['transaction'] as Map<String, dynamic>,
    );
  }

  /// Menghapus transaksi (F06 & F07)
  Future<void> delete(int transactionId) async {
    await _apiClient.deleteTransaction(_token(), transactionId);
  }

  String _token() {
    final token = _sessionTokenProvider();
    if (token == null || token.isEmpty) {
      throw ApiException(401, 'Sesi tidak tersedia.');
    }
    return token;
  }
}