class WalletValidators {
  WalletValidators._();

  static String? name(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nama dompet wajib diisi.';
    }
    return null;
  }

  static String? nonNegativeAmount(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Saldo awal wajib diisi.';
    }
    final amount = double.tryParse(value.replaceAll(',', '.'));
    if (amount == null) {
      return 'Saldo awal harus berupa angka.';
    }
    if (amount < 0) {
      return 'Saldo awal tidak boleh negatif.';
    }
    return null;
  }

  static String? positiveAmount(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nominal wajib diisi.';
    }
    final amount = double.tryParse(value.replaceAll(',', '.'));
    if (amount == null) {
      return 'Nominal harus berupa angka.';
    }
    if (amount <= 0) {
      return 'Nominal harus lebih dari nol.';
    }
    return null;
  }

  static String? walletPair(int? fromId, int? toId) {
    if (fromId == null || toId == null) {
      return 'Pilih dompet asal dan tujuan.';
    }
    if (fromId == toId) {
      return 'Dompet asal dan tujuan tidak boleh sama.';
    }
    return null;
  }
}
