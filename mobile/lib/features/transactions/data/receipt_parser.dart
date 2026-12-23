class ReceiptScanResult {
  const ReceiptScanResult({
    required this.rawText,
    this.amount,
    this.date,
    this.merchantName,
    this.suggestedCategoryKeywords = const [],
  });

  final String rawText;
  final double? amount;
  final DateTime? date;
  final String? merchantName;
  final List<String> suggestedCategoryKeywords;

  bool get hasAnyData =>
      (amount != null && amount! > 0) ||
      date != null ||
      (merchantName != null && merchantName!.isNotEmpty);
}

class ReceiptParser {
  static ReceiptScanResult parse(String rawText) {
    final lines = rawText
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    if (lines.isEmpty) {
      return ReceiptScanResult(rawText: rawText);
    }

    final merchantName = _extractMerchant(lines);
    final amount = _extractTotalAmount(lines);
    final date = _extractDate(lines);
    final keywords = _inferCategoryKeywords(rawText, merchantName);

    return ReceiptScanResult(
      rawText: rawText,
      amount: amount,
      date: date,
      merchantName: merchantName,
      suggestedCategoryKeywords: keywords,
    );
  }

  static String? _extractMerchant(List<String> lines) {
    final noisePattern = RegExp(
      r'^(npwp|jl\.|jalan|telp|phone|fax|struk|receipt|nota|kasir|cashier|tanggal|date|waktu|time|no\.|trx|id\s*:|selamat|terima\s+kasih|thank\s+you|\d+[\d\s\-/:.]*$)',
      caseSensitive: false,
    );

    for (final line in lines.take(5)) {
      if (line.length < 3) continue;
      if (noisePattern.hasMatch(line)) continue;
      final letterCount = RegExp(r'[A-Za-z]').allMatches(line).length;
      if (letterCount >= 3) {
        return line.length > 60 ? line.substring(0, 60).trim() : line;
      }
    }
    return null;
  }

  static double? _extractTotalAmount(List<String> lines) {
    final priorityKeywords = RegExp(
      r'(grand\s*total|total\s*bayar|total\s*belanja|total\s*tagihan|total\s*pembayaran|jumlah\s*bayar|\btotal\b|\bjumlah\b|\bamount\b)',
      caseSensitive: false,
    );
    final excludeKeywords = RegExp(
      r'(sub\s*total|subtotal|tunai|cash|kembali|kembalian|change|diskon|discount|ppn|pajak|tax|hemat|qty|item|poin|point)',
      caseSensitive: false,
    );

    double? priorityMatch;
    for (int i = lines.length - 1; i >= 0; i--) {
      final line = lines[i];
      if (excludeKeywords.hasMatch(line)) continue;
      if (priorityKeywords.hasMatch(line)) {
        final onSameLine = _extractLargestCurrency(line);
        if (onSameLine != null && onSameLine >= 100) {
          priorityMatch = onSameLine;
          break;
        }
        if (i + 1 < lines.length && !excludeKeywords.hasMatch(lines[i + 1])) {
          final onNextLine = _extractLargestCurrency(lines[i + 1]);
          if (onNextLine != null && onNextLine >= 100) {
            priorityMatch = onNextLine;
            break;
          }
        }
      }
    }
    if (priorityMatch != null) return priorityMatch;

    double? maxFallback;
    for (final line in lines) {
      if (excludeKeywords.hasMatch(line)) continue;
      if (RegExp(r'(telp|hp|npwp|no\.|trx|ref|kode)', caseSensitive: false).hasMatch(line)) continue;
      final candidate = _extractLargestCurrency(line);
      if (candidate != null && candidate >= 500 && candidate <= 100000000) {
        if (maxFallback == null || candidate > maxFallback) maxFallback = candidate;
      }
    }
    return maxFallback;
  }

  static double? _extractLargestCurrency(String text) {
    final matches = RegExp(
      r'(?:rp\.?\s*)?(\d{1,3}(?:[.,]\d{3})+(?:[.,]\d{1,2})?|\d{3,9})',
      caseSensitive: false,
    ).allMatches(text);
    double? best;
    for (final m in matches) {
      final raw = m.group(1);
      if (raw == null) continue;
      final parsed = _parseIndonesianNumber(raw);
      if (parsed != null && parsed >= 100 && parsed <= 100000000) {
        if (best == null || parsed > best) best = parsed;
      }
    }
    return best;
  }

  static double? _parseIndonesianNumber(String raw) {
    var clean = raw.trim();
    if (RegExp(r'[.,]\d{2}$').hasMatch(clean) && clean.length > 3) {
      clean = clean.substring(0, clean.length - 3);
    }
    clean = clean.replaceAll('.', '').replaceAll(',', '');
    return double.tryParse(clean);
  }

  static DateTime? _extractDate(List<String> lines) {
    final now = DateTime.now();
    final dmyPattern = RegExp(r'\b(0?[1-9]|[12]\d|3[01])[/\-.](0?[1-9]|1[0-2])[/\-.](20\d{2}|\d{2})\b');
    final ymdPattern = RegExp(r'\b(20\d{2})[/\-.](0?[1-9]|1[0-2])[/\-.](0?[1-9]|[12]\d|3[01])\b');
    final textMonthPattern = RegExp(r'\b(0?[1-9]|[12]\d|3[01])\s+(jan|feb|mar|apr|mei|may|jun|jul|agu|aug|sep|okt|oct|nov|des|dec)[a-z]*\s+(20\d{2})\b', caseSensitive: false);

    for (final line in lines) {
      final ymd = ymdPattern.firstMatch(line);
      if (ymd != null) {
        final dt = _safeDate(int.parse(ymd.group(1)!), int.parse(ymd.group(2)!), int.parse(ymd.group(3)!));
        if (dt != null && dt.year <= now.year + 1) return dt;
      }
      final dmy = dmyPattern.firstMatch(line);
      if (dmy != null) {
        var year = int.parse(dmy.group(3)!);
        if (year < 100) year += 2000;
        final dt = _safeDate(year, int.parse(dmy.group(2)!), int.parse(dmy.group(1)!));
        if (dt != null && dt.year <= now.year + 1) return dt;
      }
      final tm = textMonthPattern.firstMatch(line);
      if (tm != null) {
        final month = _monthFromName(tm.group(2)!);
        if (month != null) {
          final dt = _safeDate(int.parse(tm.group(3)!), month, int.parse(tm.group(1)!));
          if (dt != null) return dt;
        }
      }
    }
    return null;
  }

  static DateTime? _safeDate(int year, int month, int day) {
    if (year < 2000 || year > 2100 || month < 1 || month > 12 || day < 1 || day > 31) return null;
    final dt = DateTime(year, month, day);
    return (dt.year == year && dt.month == month && dt.day == day) ? dt : null;
  }

  static int? _monthFromName(String token) {
    return switch (token.toLowerCase().substring(0, 3)) {
      'jan' => 1, 'feb' => 2, 'mar' => 3, 'apr' => 4,
      'mei' || 'may' => 5, 'jun' => 6, 'jul' => 7, 'agu' || 'aug' => 8,
      'sep' => 9, 'okt' || 'oct' => 10, 'nov' => 11, 'des' || 'dec' => 12,
      _ => null,
    };
  }

  static List<String> _inferCategoryKeywords(String rawText, String? merchantName) {
    final lower = '${merchantName ?? ''} $rawText'.toLowerCase();
    if (RegExp(r'(indomaret|alfamart|alfamidi|supermarket|minimarket|mart|hypermart|transmart|tokopedia|shopee|belanja|store)').hasMatch(lower)) return ['belanja', 'kebutuhan', 'groceries'];
    if (RegExp(r'(pertamina|spbu|shell|vivo|bp|bensin|pertalite|pertamax|solar|grab|gojek|maxim|parkir|tol|tiket|kereta|bus|travel)').hasMatch(lower)) return ['transport', 'bensin', 'perjalanan'];
    if (RegExp(r'(kopi|coffee|cafe|kafe|resto|restoran|warung|makan|nasi|mie|ayam|bakso|kantin|food|bakery|roti|mcd|kfc|hokben|geprek|sate)').hasMatch(lower)) return ['makan', 'minum', 'konsumsi', 'kuliner'];
    if (RegExp(r'(apotek|kimia farma|k-24|guardian|watson|klinik|rumah sakit|rs\.|dokter|obat)').hasMatch(lower)) return ['kesehatan', 'obat', 'medis'];
    if (RegExp(r'(pln|listrik|pdam|air|indihome|telkom|internet|wifi|pulsa|kuota|tagihan)').hasMatch(lower)) return ['tagihan', 'utilitas', 'listrik', 'internet'];
    return const [];
  }
}