// ignore_for_file: prefer_initializing_formals

import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import 'wallet_models.dart';
import 'wallet_repository.dart';

class WalletController extends ChangeNotifier {
  WalletController({required WalletRepository repository})
    : _repository = repository;

  final WalletRepository _repository;

  List<WalletModel> _wallets = [];
  double _totalBalance = 0;
  bool _loading = false;
  bool _mutating = false;
  bool _includeArchived = false;
  String? _error;
  String? _lastMessage;
  Map<String, List<String>> _fieldErrors = const {};

  List<WalletModel> get wallets => List.unmodifiable(_wallets);
  double get totalBalance => _totalBalance;
  bool get loading => _loading;
  bool get mutating => _mutating;
  bool get includeArchived => _includeArchived;
  String? get error => _error;
  String? get lastMessage => _lastMessage;
  Map<String, List<String>> get fieldErrors => Map.unmodifiable(_fieldErrors);

  Future<void> load({bool includeArchived = false}) async {
    _loading = true;
    _includeArchived = includeArchived;
    _error = null;
    notifyListeners();

    try {
      final result = await _repository.list(includeArchived: includeArchived);
      _wallets = result.wallets;
      _totalBalance = result.totalBalance;
    } on ApiException catch (error) {
      _error = error.message;
    } catch (_) {
      _error = 'Tidak dapat memuat dompet. Periksa koneksi.';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> create(Map<String, dynamic> body) async {
    return _mutate(() async {
      await _repository.create(body);
      await load(includeArchived: _includeArchived);
    });
  }

  Future<bool> update(int walletId, Map<String, dynamic> body) async {
    return _mutate(() async {
      await _repository.update(walletId, body);
      await load(includeArchived: _includeArchived);
    });
  }

  Future<bool> delete(int walletId) async {
    return _mutate(() async {
      final response = await _repository.delete(walletId);
      _lastMessage = response['message'] as String?;
      await load(includeArchived: _includeArchived);
    });
  }

  Future<bool> archive(int walletId) async {
    return _mutate(() async {
      await _repository.archive(walletId);
      await load(includeArchived: _includeArchived);
    });
  }

  Future<bool> unarchive(int walletId) async {
    return _mutate(() async {
      await _repository.unarchive(walletId);
      await load(includeArchived: _includeArchived);
    });
  }

  Future<WalletModel?> ensureNamedWallet({
    required String name,
    required String type,
  }) async {
    if (_mutating) {
      return null;
    }
    final normalizedName = name.trim().toLowerCase();
    if (normalizedName.isEmpty) {
      _error = 'Nama dompet aplikasi tidak valid.';
      notifyListeners();
      return null;
    }

    _mutating = true;
    _error = null;
    _fieldErrors = const {};
    notifyListeners();

    try {
      final existingWallets = await _repository.list(includeArchived: true);
      final matchingWallets =
          existingWallets.wallets
              .where(
                (wallet) => wallet.name.trim().toLowerCase() == normalizedName,
              )
              .toList()
            ..sort(
              (a, b) => a.isArchived == b.isArchived
                  ? 0
                  : a.isArchived
                  ? 1
                  : -1,
            );
      final matchingWallet = matchingWallets.isEmpty
          ? null
          : matchingWallets.first;
      final wallet = matchingWallet == null
          ? await _repository.create({
              'name': name.trim(),
              'type': type,
              'initial_balance': 0,
            })
          : matchingWallet.isArchived
          ? await _repository.unarchive(matchingWallet.id)
          : matchingWallet;
      final refreshedWallets = await _repository.list();
      _wallets = refreshedWallets.wallets;
      _totalBalance = refreshedWallets.totalBalance;
      return wallet;
    } on ApiException catch (error) {
      _error = error.message;
      _fieldErrors = error.fieldErrors;
    } on Object {
      _error =
          'Dompet aplikasi gagal disiapkan. Periksa koneksi dan coba lagi.';
    } finally {
      _mutating = false;
      notifyListeners();
    }
    return null;
  }

  Future<WalletTransferResult?> transfer(Map<String, dynamic> body) async {
    _mutating = true;
    _error = null;
    _lastMessage = null;
    _fieldErrors = const {};
    notifyListeners();

    try {
      final result = await _repository.transfer(body);
      await load(includeArchived: _includeArchived);
      return result;
    } on ApiException catch (error) {
      _error = error.message;
      _fieldErrors = error.fieldErrors;
    } catch (_) {
      _error = 'Transfer gagal. Periksa koneksi dan coba lagi.';
    } finally {
      _mutating = false;
      notifyListeners();
    }
    return null;
  }

  void clearMessages() {
    _error = null;
    _lastMessage = null;
    _fieldErrors = const {};
    notifyListeners();
  }

  Future<bool> _mutate(Future<void> Function() action) async {
    _mutating = true;
    _error = null;
    _lastMessage = null;
    _fieldErrors = const {};
    notifyListeners();

    try {
      await action();
      return true;
    } on ApiException catch (error) {
      _error = error.message;
      _fieldErrors = error.fieldErrors;
    } catch (_) {
      _error = 'Permintaan gagal. Periksa koneksi dan coba lagi.';
    } finally {
      _mutating = false;
      notifyListeners();
    }
    return false;
  }
}
