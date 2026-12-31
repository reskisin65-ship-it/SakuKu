import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class ApiException implements Exception {
  ApiException(this.statusCode, this.message, {this.fieldErrors = const {}});

  final int statusCode;
  final String message;
  final Map<String, List<String>> fieldErrors;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _baseUrl = baseUrl ?? ApiConfig.baseUrl;

  final http.Client _client;
  final String _baseUrl;

  Future<Map<String, dynamic>> firebaseLogin(String idToken) async {
    return _post('/auth/firebase', {'id_token': idToken});
  }

  Future<Map<String, dynamic>> savingsGoals(String token) => _get('/savings-goals', token);
  Future<Map<String, dynamic>> savingsPost(String path, Map<String, dynamic> body, String token) =>
      _post('/savings-goals$path', body, token);

  Future<Map<String, dynamic>> tagsGet(String path, String token) => _get(path, token);
  Future<Map<String, dynamic>> tagsSave(int id, List<String> tags, String token) =>
      _post('/transactions/$id/tags', {'tags': tags}, token);

  Future<Map<String, dynamic>> me(String sessionToken) async {
    return _get('/me', sessionToken);
  }

  // Unggah foto profil
  Future<Map<String, dynamic>> uploadPhoto(
    String sessionToken,
    String path,
  ) async {
    final request =
        http.MultipartRequest(
            'POST',
            Uri.parse('${ApiConfig.baseUrl}/me/photo'),
          )
          ..headers['Accept'] = 'application/json'
          ..headers['Authorization'] = 'Bearer $sessionToken'
          ..files.add(await http.MultipartFile.fromPath('photo', path));

    return _decode(await http.Response.fromStream(await _client.send(request)));
  }

  // Ubah nama profil
  Future<Map<String, dynamic>> updateProfile(
    String sessionToken,
    String name,
    String currency,
  ) async {
    return _put('/me', {'name': name, 'currency': currency}, sessionToken);
  }

  Future<Map<String, dynamic>> updateDailyReminderTime(
    String sessionToken,
    String? time,
  ) async {
    return _put('/me/daily-reminder', {
      'daily_reminder_time': time,
    }, sessionToken);
  }

  Future<Map<String, dynamic>> logout(String sessionToken) async {
    return _post('/auth/logout', null, sessionToken);
  }

  Future<Map<String, dynamic>> registerDeviceToken(
    String sessionToken, {
    required String token,
    required String platform,
  }) async {
    return _post('/device-tokens', {
      'token': token,
      'platform': platform,
    }, sessionToken);
  }

  Future<Map<String, dynamic>> deleteDeviceToken(
    String sessionToken,
    String token,
  ) async {
    return _delete('/device-tokens', sessionToken, {'token': token});
  }

  Future<Map<String, dynamic>> wallets(
    String sessionToken, {
    bool includeArchived = false,
  }) async {
    final query = includeArchived ? '?include_archived=1' : '';
    return _get('/wallets$query', sessionToken);
  }

  Future<Map<String, dynamic>> createWallet(
    String sessionToken,
    Map<String, dynamic> body,
  ) async {
    return _post('/wallets', body, sessionToken);
  }

  Future<Map<String, dynamic>> updateWallet(
    String sessionToken,
    int walletId,
    Map<String, dynamic> body,
  ) async {
    return _put('/wallets/$walletId', body, sessionToken);
  }

  Future<Map<String, dynamic>> deleteWallet(
    String sessionToken,
    int walletId,
  ) async {
    return _delete('/wallets/$walletId', sessionToken);
  }

  Future<Map<String, dynamic>> archiveWallet(
    String sessionToken,
    int walletId,
  ) async {
    return _post('/wallets/$walletId/archive', null, sessionToken);
  }

  Future<Map<String, dynamic>> unarchiveWallet(
    String sessionToken,
    int walletId,
  ) async {
    return _post('/wallets/$walletId/unarchive', null, sessionToken);
  }

  Future<Map<String, dynamic>> transfer(
    String sessionToken,
    Map<String, dynamic> body,
  ) async {
    return _post('/wallets/transfer', body, sessionToken);
  }

  Future<Map<String, dynamic>> budgets(
    String sessionToken,
    int month,
    int year,
  ) async {
    return _get('/budgets?month=$month&year=$year', sessionToken);
  }

  Future<Map<String, dynamic>> createBudget(
    String sessionToken,
    Map<String, dynamic> body,
  ) async {
    return _post('/budgets', body, sessionToken);
  }

  Future<Map<String, dynamic>> updateBudget(
    String sessionToken,
    int budgetId,
    Map<String, dynamic> body,
  ) async {
    return _put('/budgets/$budgetId', body, sessionToken);
  }

  Future<Map<String, dynamic>> deleteBudget(
    String sessionToken,
    int budgetId,
  ) async {
    return _delete('/budgets/$budgetId', sessionToken);
  }

    // A01: template transaksi favorit
  Future<Map<String, dynamic>> templates(String sessionToken) =>
      _get('/templates', sessionToken);

  Future<Map<String, dynamic>> createTemplate(
    String sessionToken,
    Map<String, dynamic> body,
  ) => _post('/templates', body, sessionToken);

  Future<Map<String, dynamic>> deleteTemplate(String sessionToken, int id) =>
      _delete('/templates/$id', sessionToken);
  Future<Map<String, dynamic>> categories(
    String sessionToken,
    String type,
  ) async {
    return _get('/categories?type=$type', sessionToken);
  }

  // BARU: tambah (tanpa id) atau ubah (dengan id) kategori
  Future<void> saveCategory(
    String sessionToken,
    Map<String, dynamic> body, [
    int? id,
  ]) => id == null
      ? _post('/categories', body, sessionToken)
      : _put('/categories/$id', body, sessionToken);

  // BARU: hapus kategori
  Future<void> deleteCategory(String sessionToken, int id) =>
      _delete('/categories/$id', sessionToken);

  // Kategori bawaan, khusus Admin
  Future<Map<String, dynamic>> adminCategories(
    String sessionToken,
    String type,
  ) async {
    return _get('/admin/categories?type=$type', sessionToken);
  }

  Future<void> saveAdminCategory(
    String sessionToken,
    Map<String, dynamic> body, [
    int? id,
  ]) => id == null
      ? _post('/admin/categories', body, sessionToken)
      : _put('/admin/categories/$id', body, sessionToken);

  Future<void> deleteAdminCategory(String sessionToken, int id) =>
      _delete('/admin/categories/$id', sessionToken);

  // Kelola pengguna dan statistik, khusus Admin
  Future<Map<String, dynamic>> adminUsers(String sessionToken) async {
    return _get('/admin/users', sessionToken);
  }

  Future<void> setAdminUserActive(
    String sessionToken,
    int id,
    bool isActive,
  ) async {
    await _put('/admin/users/$id', {'is_active': isActive}, sessionToken);
  }

  Future<Map<String, dynamic>> adminStatistics(String sessionToken) async {
    return _get('/admin/statistics', sessionToken);
  }

  Future<Map<String, dynamic>> home(
    String sessionToken,
    int month,
    int year,
  ) async {
    return _get('/home?month=$month&year=$year', sessionToken);
  }

  Future<Map<String, dynamic>> syncTransactions(
    String sessionToken,
    List<Map<String, dynamic>> items,
  ) async {
    return _post('/transactions/sync', {'items': items}, sessionToken);
  }

  Future<Map<String, dynamic>> _get(String path, String sessionToken) async {
    final response = await _client.get(
      Uri.parse('$_baseUrl$path'),
      headers: _headers(sessionToken),
    );
    return _decode(response);
  }

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic>? body, [
    String? sessionToken,
  ]) async {
    final response = await _client.post(
      Uri.parse('$_baseUrl$path'),
      headers: _headers(sessionToken),
      body: body == null ? null : jsonEncode(body),
    );
    return _decode(response);
  }

  Future<Map<String, dynamic>> _put(
    String path,
    Map<String, dynamic> body,
    String sessionToken,
  ) async {
    final response = await _client.put(
      Uri.parse('$_baseUrl$path'),
      headers: _headers(sessionToken),
      body: jsonEncode(body),
    );
    return _decode(response);
  }

  Future<Map<String, dynamic>> _delete(
    String path,
    String sessionToken, [
    Map<String, dynamic>? body,
  ]) async {
    final response = await _client.delete(
      Uri.parse('$_baseUrl$path'),
      headers: _headers(sessionToken),
      body: body == null ? null : jsonEncode(body),
    );
    return _decode(response);
  }

  // === FITUR DENIS: F06 & F07 (Transaksi Pendapatan & Pengeluaran + Foto Struk) ===

  Future transactionCategories(String sessionToken, {String? type}) async {
    final query = type == null ? '' : '?type=${Uri.encodeQueryComponent(type)}';
    return _get('/categories$query', sessionToken);
  }

  Future transactions(
    String sessionToken, {
    String? type,
    Map<String, String> filters = const {},
  }) async {
    final params = {...filters, if (type != null) 'type': type};
    final query = params.isEmpty
        ? ''
        : '?${Uri(queryParameters: params).query}';
    return _get('/transactions$query', sessionToken);
  }

  Future createTransaction(
    String sessionToken, {
    required Map<String, String> fields,
    String? receiptFilePath,
  }) async {
    return _sendMultipartTransaction(
      sessionToken,
      path: '/transactions',
      fields: fields,
      receiptFilePath: receiptFilePath,
    );
  }

  Future updateTransaction(
    String sessionToken,
    int transactionId, {
    required Map<String, String> fields,
    String? receiptFilePath,
  }) async {
    return _sendMultipartTransaction(
      sessionToken,
      path: '/transactions/$transactionId',
      fields: fields,
      receiptFilePath: receiptFilePath,
    );
  }

  Future deleteTransaction(String sessionToken, int transactionId) async {
    return _delete('/transactions/$transactionId', sessionToken);
  }

  Future _sendMultipartTransaction(
    String sessionToken, {
    required String path,
    required Map<String, String> fields,
    String? receiptFilePath,
  }) async {
    final request = http.MultipartRequest('POST', Uri.parse('$_baseUrl$path'))
      ..headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer $sessionToken',
      })
      ..fields.addAll(fields);

    if (receiptFilePath != null && receiptFilePath.isNotEmpty) {
      request.files.add(
        await http.MultipartFile.fromPath('receipt', receiptFilePath),
      );
    }

    final streamed = await _client.send(request);
    final response = await http.Response.fromStream(streamed);
    return _decode(response);
  }

  // === FITUR DENIS: F10 & F11 (Dashboard Analitik Bulanan & Tahunan) ===

  Future monthlyAnalytics(
    String sessionToken, {
    required int month,
    required int year,
  }) async {
    return _get('/analytics/monthly?month=$month&year=$year', sessionToken);
  }

  Future financialInsights(
    String sessionToken, {
    required int month,
    required int year,
  }) async {
    return _get('/insights?month=$month&year=$year', sessionToken);
  }

  Future yearlyAnalytics(String sessionToken, {required int year}) async {
    return _get('/analytics/yearly?year=$year', sessionToken);
  }

  /// Unduh file laporan (CSV/PDF) dari backend.
  Future<({Uint8List bytes, String fileName})> exportReport(
    String sessionToken, {
    required String format,
    required String period,
    required int year,
    int? month,
  }) async {
    final query = StringBuffer(
      '/reports/export?format=$format&period=$period&year=$year',
    );
    if (month != null) query.write('&month=$month');
    final response = await _client.get(
      Uri.parse('$_baseUrl$query'),
      headers: _headers(sessionToken),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      _decode(response); // melempar ApiException dengan pesan backend
      throw ApiException(response.statusCode, 'Ekspor laporan gagal.');
    }
    final disposition = response.headers['content-disposition'] ?? '';
    final match = RegExp(r'filename="([^"]+)"').firstMatch(disposition);
    return (
      bytes: response.bodyBytes,
      fileName: match?.group(1) ?? 'sakuku-laporan.$format',
    );
  }

  // === FITUR DENIS: A03 (Catatan Utang & Piutang) ===

  Future<Map<String, dynamic>> debts(
    String sessionToken, {
    String? type,
    String? status,
  }) async {
    final params = <String, String>{
      if (type != null && type.isNotEmpty) 'type': type,
      if (status != null && status.isNotEmpty) 'status': status,
    };
    final query = params.isEmpty ? '' : '?${Uri(queryParameters: params).query}';
    return _get('/debts$query', sessionToken);
  }

  Future<Map<String, dynamic>> createDebt(
    String sessionToken,
    Map<String, dynamic> body,
  ) async {
    return _post('/debts', body, sessionToken);
  }

  Future<Map<String, dynamic>> updateDebt(
    String sessionToken,
    int debtId,
    Map<String, dynamic> body,
  ) async {
    return _put('/debts/$debtId', body, sessionToken);
  }

  Future<Map<String, dynamic>> deleteDebt(
    String sessionToken,
    int debtId,
  ) async {
    return _delete('/debts/$debtId', sessionToken);
  }

  Future<Map<String, dynamic>> payDebtInstallment(
    String sessionToken,
    int debtId,
    Map<String, dynamic> body,
  ) async {
    return _post('/debts/$debtId/payments', body, sessionToken);
  }

  Future<Map<String, dynamic>> settleDebt(
    String sessionToken,
    int debtId,
  ) async {
    return _post('/debts/$debtId/settle', null, sessionToken);
  }
  Map<String, String> _headers(String? sessionToken) {
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (sessionToken != null) 'Authorization': 'Bearer $sessionToken',
    };
  }

  Map<String, dynamic> _decode(http.Response response) {
    final Map<String, dynamic> payload;
    try {
      payload = jsonDecode(response.body) as Map<String, dynamic>;
    } on FormatException {
      throw ApiException(response.statusCode, 'Respons backend tidak valid.');
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return payload;
    }

    final message = payload['message'];
    final fieldErrors = <String, List<String>>{};
    final rawErrors = payload['errors'];
    if (rawErrors is Map) {
      for (final entry in rawErrors.entries) {
        final value = entry.value;
        if (value is List) {
          fieldErrors[entry.key.toString()] = value
              .whereType<String>()
              .toList();
        }
      }
    }

    throw ApiException(
      response.statusCode,
      message is String && message.isNotEmpty
          ? message
          : 'Permintaan tidak dapat diproses.',
      fieldErrors: fieldErrors,
    );
  }
}
