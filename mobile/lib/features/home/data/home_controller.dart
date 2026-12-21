// ignore_for_file: prefer_initializing_formals

import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import 'home_models.dart';
import 'home_repository.dart';

class HomeController extends ChangeNotifier {
  HomeController({required HomeRepository repository})
    : _repository = repository;

  final HomeRepository _repository;

  HomeModel? _data;
  bool _loading = false;
  String? _error;

  HomeModel? get data => _data;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> load(int month, int year) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      _data = await _repository.load(month, year);
    } on ApiException catch (error) {
      _error = error.message;
    } catch (_) {
      _error = 'Tidak dapat memuat ringkasan. Periksa koneksi.';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}
