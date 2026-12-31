import 'package:flutter_test/flutter_test.dart';
import 'package:catat_uang/parser/receipt_parser.dart';

void main() {
  test('parses Indomaret receipt with GRAND TOTAL, SUBTOTAL, PPN, KEMBALI', () {
    const ocrText = '''
PT INDOMARCO PRISMATAMA
JL. SUDIRMAN NO 12
28/12/2026 14:22
ROTI TAWAR        18.500
SUSU UHT          24.900
KOPI BOTOL        44.000
SUBTOTAL          87.400
PPN                8.740
GRAND TOTAL       Rp 87.400
TUNAI            100.000
KEMBALI           12.600
''';
    final res = ReceiptParser.parse(ocrText);
    expect(res.merchant, 'PT INDOMARCO PRISMATAMA');
    expect(res.amount, 87400);
    expect(res.occurredAt, DateTime(2026, 12, 28, 12, 0));
    expect(res.confidence, greaterThanOrEqualTo(0.8));
  });

  test('parses Kopi Kenangan receipt with TOTAL BAYAR', () {
    const ocrText = '''
Kopi Kenangan
2026-12-29
Es Kopi Kenangan Mantan  22.000
Total Bayar Rp22.000
''';
    final res = ReceiptParser.parse(ocrText);
    expect(res.merchant, 'Kopi Kenangan');
    expect(res.amount, 22000);
    expect(res.occurredAt, DateTime(2026, 12, 29, 12, 0));
  });

  test('handles unreadable OCR text gracefully with low confidence', () {
    final res = ReceiptParser.parse('... blur ...');
    expect(res.amount, isNull);
    expect(res.confidence, lessThan(0.5));
  });
}
