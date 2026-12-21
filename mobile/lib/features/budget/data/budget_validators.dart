class BudgetValidators {
  BudgetValidators._();

  static String? amount(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Batas anggaran wajib diisi.';
    }
    final amount = double.tryParse(value.replaceAll(',', '.'));
    if (amount == null) {
      return 'Batas anggaran harus berupa angka.';
    }
    if (amount <= 0) {
      return 'Batas anggaran harus lebih dari nol.';
    }
    return null;
  }

  static String? category(int? value) {
    if (value == null) {
      return 'Pilih kategori pengeluaran.';
    }
    return null;
  }
}
