import 'package:flutter/services.dart';

class QuickShortcutWidgetService {
  QuickShortcutWidgetService({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('sakuku/shortcuts_widget');

  final MethodChannel _channel;
  ValueChanged<String>? _onQuickAction;

  void attachQuickActionHandler(ValueChanged<String> handler) {
    _onQuickAction = handler;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onQuickAction') {
        final action = call.arguments;
        if (action is String && action.isNotEmpty) {
          _onQuickAction?.call(action);
        }
      }
    });
  }

  Future<String?> consumeInitialQuickAction() async {
    try {
      final action = await _channel.invokeMethod<String>('consumeInitialQuickAction');
      if (action != null && action.isNotEmpty) {
        return action;
      }
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
    return null;
  }

  Future<void> refreshDynamicShortcuts() async {
    try {
      await _channel.invokeMethod<bool>('refreshDynamicShortcuts');
    } on MissingPluginException {
      // Abaikan pada platform non-Android
    } on PlatformException {
      // Abaikan jika launcher tidak mendukung dynamic shortcuts
    }
  }

  Future<void> updateWidgetSummary({
    required String balanceText,
    required String summaryText,
    required String periodText,
  }) async {
    try {
      await _channel.invokeMethod<bool>('updateWidgetSummary', {
        'balanceText': balanceText,
        'summaryText': summaryText,
        'periodText': periodText,
      });
    } on MissingPluginException {
      // Abaikan pada platform non-Android
    } on PlatformException {
      // Abaikan jika gagal memperbarui widget
    }
  }

  /// Kosongkan ringkasan widget (dipakai saat logout agar saldo lama
  /// tidak tetap tampil di layar utama HP).
  Future<void> clearWidgetSummary() => updateWidgetSummary(
        balanceText: 'Rp0',
        summaryText: 'Masuk: Rp0  \u2022  Keluar: Rp0',
        periodText: 'Masuk untuk melihat ringkasan',
      );

  Future<bool> requestPinWidget() async {
    try {
      final result = await _channel.invokeMethod<bool>('requestPinWidget');
      return result == true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
