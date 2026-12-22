// ignore_for_file: prefer_initializing_formals

import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import 'budget_models.dart';
import 'budget_repository.dart';

class BudgetController extends ChangeNotifier {
  BudgetController({required BudgetRepository repository})
    : _repository = repository;

  final BudgetRepository _repository;

  List<BudgetModel> _budgets = [];
  List<CategoryModel> _categories = [];
  List<CategoryModel> _incomeCategories = [];
  bool _loading = false;
  bool _mutating = false;
  String? _error;
  Map<String, List<String>> _fieldErrors = const {};

  List<BudgetModel> get budgets => List.unmodifiable(_budgets);
  List<CategoryModel> get categories => List.unmodifiable(_categories);
  List<CategoryModel> get incomeCategories =>
      List.unmodifiable(_incomeCategories);
  bool get loading => _loading;
  bool get mutating => _mutating;
  String? get error => _error;
  Map<String, List<String>> get fieldErrors => Map.unmodifiable(_fieldErrors);

  Future<void> load(int month, int year) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _repository.list(month, year);
      _budgets = result.budgets;
    } on ApiException catch (error) {
      _error = error.message;
    } catch (_) {
      _error = 'Tidak dapat memuat anggaran. Periksa koneksi.';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadCategories() async {
    try {
      final result = await _repository.categories();
      _categories = result.categories;
      notifyListeners();
    } on ApiException catch (error) {
      _error = error.message;
      notifyListeners();
    }
  }

  Future<void> loadIncomeCategories() async {
    try {
      final result = await _repository.categories(type: 'pendapatan');
      _incomeCategories = result.categories;
      notifyListeners();
    } on ApiException catch (error) {
      _error = error.message;
      notifyListeners();
    }
  }

  Future<bool> create(Map<String, dynamic> body, int month, int year) async {
    return _mutate(() async {
      await _repository.create(body);
      await load(month, year);
    });
  }

  Future<bool> update(
    int budgetId,
    double amountLimit,
    int month,
    int year,
  ) async {
    return _mutate(() async {
      await _repository.update(budgetId, amountLimit);
      await load(month, year);
    });
  }

  Future<bool> delete(int budgetId, int month, int year) async {
    return _mutate(() async {
      await _repository.delete(budgetId);
      await load(month, year);
    });
  }

  Future<bool> _mutate(Future<void> Function() action) async {
    _mutating = true;
    _error = null;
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
