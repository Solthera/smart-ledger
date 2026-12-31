import 'package:flutter_test/flutter_test.dart';
import 'package:catat_uang/parser/amount_parser.dart';
import 'package:catat_uang/parser/parse_result.dart';
import 'package:catat_uang/parser/parser_engine.dart';

void main() {
  final ts = DateTime(2026, 12, 29, 9, 0);

  test('parseRupiahAmount handles Indonesian formats', () {
    expect(parseRupiahAmount('Transaksi Rp45.000 berhasil'), 45000);
    expect(parseRupiahAmount('Transfer Rp 1.250.000,00 ke Budi'), 1250000);
    expect(parseRupiahAmount('Pembayaran IDR 87.400 di Indomaret'), 87400);
    expect(parseRupiahAmount('Tidak ada nominal'), isNull);
  });

  test('parses outgoing transactions across all 5 supported apps', () {
    final samples = <(String, String, String, int, String?)>[
      (
        'com.bca',
        'BCA mobile',
        'Transaksi Berhasil Rp45.000 ke KOPI KENANGAN via QRIS',
        45000,
        'KOPI KENANGAN',
      ),
      (
        'id.bmri.livin',
        "Livin' by Mandiri",
        'Pembayaran QRIS Rp 87.400 di Indomaret berhasil',
        87400,
        'Indomaret',
      ),
      (
        'com.gojek.gopay',
        'GoPay',
        'Pembayaran Rp18.500 di Warung Bu Sri berhasil',
        18500,
        'Warung Bu Sri',
      ),
      (
        'id.co.ovo',
        'OVO',
        'Pembayaran sebesar Rp 32.000 ke GrabFood berhasil',
        32000,
        'GrabFood',
      ),
      (
        'id.dana',
        'DANA',
        'Transfer berhasil ke Budi Santoso sebesar Rp250.000',
        250000,
        'Budi Santoso',
      ),
    ];

    for (final (pkg, title, body, expectedAmount, expectedMerchant) in samples) {
      final result = ParserEngine.parse(
        RawNotificationInput(
          packageName: pkg,
          title: title,
          body: body,
          timestamp: ts,
        ),
      );
      expect(result, isA<TransactionDraft>(), reason: 'Failed for $pkg');
      final draft = result as TransactionDraft;
      expect(draft.amount, expectedAmount);
      expect(draft.direction, 'out');
      expect(draft.merchant, expectedMerchant);
    }
  });

  test('parses incoming transfer / top up', () {
    final result = ParserEngine.parse(
      RawNotificationInput(
        packageName: 'com.bca',
        title: 'BCA mobile',
        body: 'Transfer masuk Rp500.000 dari Andi Wijaya',
        timestamp: ts,
      ),
    );
    expect(result, isA<TransactionDraft>());
    final draft = result as TransactionDraft;
    expect(draft.amount, 500000);
    expect(draft.direction, 'in');
    expect(draft.merchant, 'Andi Wijaya');

    final gopayIn = ParserEngine.parse(
      RawNotificationInput(
        packageName: 'com.gojek.gopay',
        title: 'GoPay',
        body: 'Anda telah menerima GoPay sebanyak Rp5.000.',
        timestamp: ts,
      ),
    );
    expect(gopayIn, isA<TransactionDraft>());
    final gopayDraft = gopayIn as TransactionDraft;
    expect(gopayDraft.amount, 5000);
    expect(gopayDraft.direction, 'in');
  });

  test('filters OTP, promo, and balance info as NoiseResult', () {
    final otp = ParserEngine.parse(
      RawNotificationInput(
        packageName: 'com.bca',
        title: 'BCA mobile',
        body: 'Kode OTP Anda 123456 jangan berikan ke siapa pun',
        timestamp: ts,
      ),
    );
    expect(otp, isA<NoiseResult>());

    final promo = ParserEngine.parse(
      RawNotificationInput(
        packageName: 'com.gojek.gopay',
        title: 'GoPay',
        body: 'Promo cashback hingga Rp25.000 khusus hari ini!',
        timestamp: ts,
      ),
    );
    expect(promo, isA<NoiseResult>());

    final info = ParserEngine.parse(
      RawNotificationInput(
        packageName: 'id.dana',
        title: 'DANA',
        body: 'Info saldo Anda saat ini Rp1.200.000',
        timestamp: ts,
      ),
    );
    expect(info, isA<NoiseResult>());
  });

  test('returns NeedsReviewResult for unparseable format', () {
    final missingAmount = ParserEngine.parse(
      RawNotificationInput(
        packageName: 'com.bca',
        title: 'BCA mobile',
        body: 'Transaksi Anda berhasil diproses',
        timestamp: ts,
      ),
    );
    expect(missingAmount, isA<NeedsReviewResult>());

    final ambiguousDir = ParserEngine.parse(
      RawNotificationInput(
        packageName: 'id.dana',
        title: 'DANA',
        body: 'Mutasi rekening Rp75.000 tercatat',
        timestamp: ts,
      ),
    );
    expect(ambiguousDir, isA<NeedsReviewResult>());
  });

  test('Bank Jago QRIS with Terima kasih or Penerima parses as outgoing', () {
    final jagoQris = ParserEngine.parse(
      RawNotificationInput(
        packageName: 'com.google.android.gm',
        title: 'Bank Jago - Transaksi QRIS berhasil',
        body:
            'Pembayaran QRIS sebesar Rp 25.000 di WARUNG KOPI telah diterima oleh merchant. Terima kasih telah menggunakan Bank Jago.',
        timestamp: ts,
      ),
    );
    expect(jagoQris, isA<TransactionDraft>());
    final draft = jagoQris as TransactionDraft;
    expect(draft.amount, 25000);
    expect(draft.direction, 'out');

    final jagoBestEffort = ParserEngine.tryBestEffortDraft(
      RawNotificationInput(
        packageName: 'com.jago.digitalBanking',
        title: 'Bank Jago',
        body: 'Pembayaran QRIS Rp 18.000. Nama Penerima: CAFE. Terima kasih.',
        timestamp: ts,
      ),
    );
    expect(jagoBestEffort, isNotNull);
    expect(jagoBestEffort!.direction, 'out');
  });
}
