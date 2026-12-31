class ReceiptParseResult {
  final int? amount;
  final String? merchant;
  final DateTime? occurredAt;
  final double confidence;
  final String rawText;

  const ReceiptParseResult({
    this.amount,
    this.merchant,
    this.occurredAt,
    required this.confidence,
    required this.rawText,
  });
}

class ReceiptParser {
  static final _skipMerchantPattern = RegExp(
    r'^(?:npwp|telp|tlp|hp|jl\.|jalan|struk|nota|kasir|no\.|tanggal|tgl|receipt|invoice|\d+[\d\s\-/.,:]*)$',
    caseSensitive: false,
  );

  static final _totalPriorityPattern = RegExp(
    r'\b(grand\s*total|total\s*bayar|total\s*belanja|total\s*tagihan|total|jumlah|bayar)\b',
    caseSensitive: false,
  );

  static final _ignoreAmountLinePattern = RegExp(
    r'\b(sub\s*total|subtotal|kembali|kembalian|tunai|cash|ppn|pajak|diskon|hemat|npwp|telp)\b',
    caseSensitive: false,
  );

  static final _amountRegex = RegExp(
    r'(?:Rp\.?|IDR)?\s*([0-9]{1,3}(?:[.,][0-9]{3})+|[0-9]{4,})(?:[.,]([0-9]{1,2}))?\b',
    caseSensitive: false,
  );

  static final _dmyNumeric = RegExp(
    r'\b([0-3]?\d)[/\-]([01]?\d)[/\-](20\d{2})\b',
  );

  static final _ymdNumeric = RegExp(
    r'\b(20\d{2})[/\-]([01]?\d)[/\-]([0-3]?\d)\b',
  );

  static ReceiptParseResult parse(String ocrText, {DateTime? fallbackDate}) {
    final lines = ocrText
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final merchant = _extractMerchant(lines);
    final (amount, usedPriority) = _extractTotalAmount(lines);
    final parsedDate = _extractDate(ocrText);

    double confidence;
    if (amount != null && usedPriority && merchant != null && parsedDate != null) {
      confidence = 0.85;
    } else if (amount != null && usedPriority && merchant != null) {
      confidence = 0.78;
    } else if (amount != null && usedPriority) {
      confidence = 0.72;
    } else if (amount != null) {
      confidence = 0.55;
    } else {
      confidence = 0.25;
    }

    return ReceiptParseResult(
      amount: amount,
      merchant: merchant,
      occurredAt: parsedDate ?? fallbackDate ?? DateTime.now(),
      confidence: confidence,
      rawText: ocrText,
    );
  }

  static String? _extractMerchant(List<String> lines) {
    for (final line in lines.take(5)) {
      if (line.length < 3) continue;
      if (_skipMerchantPattern.hasMatch(line)) continue;
      if (!RegExp(r'[A-Za-z]').hasMatch(line)) continue;
      return line.replaceAll(RegExp(r'\s+'), ' ');
    }
    return null;
  }

  static (int?, bool) _extractTotalAmount(List<String> lines) {
    // Pass 1: priority total lines (bottom-up so GRAND TOTAL beats earlier lines).
    for (final line in lines.reversed) {
      if (_ignoreAmountLinePattern.hasMatch(line)) continue;
      if (_totalPriorityPattern.hasMatch(line)) {
        final amount = _extractLargestInLine(line);
        if (amount != null) return (amount, true);
      }
    }

    // Pass 2: fallback to largest plausible Rupiah amount on the receipt.
    int? maxAmount;
    for (final line in lines) {
      if (_ignoreAmountLinePattern.hasMatch(line)) continue;
      final amount = _extractLargestInLine(line);
      if (amount != null && (maxAmount == null || amount > maxAmount)) {
        maxAmount = amount;
      }
    }
    return (maxAmount, false);
  }

  static int? _extractLargestInLine(String line) {
    int? best;
    for (final match in _amountRegex.allMatches(line)) {
      final whole = match.group(1);
      if (whole == null) continue;
      final digits = whole.replaceAll(RegExp(r'[.,]'), '');
      final val = int.tryParse(digits);
      if (val != null && val >= 100 && val <= 1000000000) {
        if (best == null || val > best) best = val;
      }
    }
    return best;
  }

  static DateTime? _extractDate(String text) {
    final dmy = _dmyNumeric.firstMatch(text);
    if (dmy != null) {
      final d = int.tryParse(dmy.group(1)!);
      final m = int.tryParse(dmy.group(2)!);
      final y = int.tryParse(dmy.group(3)!);
      if (d != null && m != null && y != null && m >= 1 && m <= 12 && d >= 1 && d <= 31) {
        return DateTime(y, m, d, 12, 0);
      }
    }

    final ymd = _ymdNumeric.firstMatch(text);
    if (ymd != null) {
      final y = int.tryParse(ymd.group(1)!);
      final m = int.tryParse(ymd.group(2)!);
      final d = int.tryParse(ymd.group(3)!);
      if (d != null && m != null && y != null && m >= 1 && m <= 12 && d >= 1 && d <= 31) {
        return DateTime(y, m, d, 12, 0);
      }
    }
    return null;
  }
}
