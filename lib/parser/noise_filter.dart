import 'parse_result.dart';

final _otpPattern = RegExp(
  r'\b(OTP|one[- ]time (?:password|code)|kode (?:verifikasi|rahasia|keamanan|otp)|pin transaksi|token)\b',
  caseSensitive: false,
);

final _promoPattern = RegExp(
  r'\b(promo|diskon|potongan harga|voucher|gratis ongkir|cashback hingga|penawaran|undian|hemat hingga|spesial untukmu|klaim sekarang)\b',
  caseSensitive: false,
);

final _txVerbPattern = RegExp(
  r'\b(transaksi berhasil|pembayaran berhasil|transfer berhasil|dana masuk|terima|diterima|telah dibayar|berhasil dibayar|top up berhasil)\b',
  caseSensitive: false,
);

final _infoPattern = RegExp(
  r'\b(info saldo|cek saldo|saldo anda saat ini|login baru|perangkat baru|update aplikasi|pembaruan sistem)\b',
  caseSensitive: false,
);

/// Returns [NoiseResult] when a notification is OTP, promo, or non-transactional info.
NoiseResult? checkNoise(RawNotificationInput input) {
  final text = input.combinedText;
  if (_otpPattern.hasMatch(text)) {
    return const NoiseResult(reason: 'otp_or_security_code');
  }
  if (_promoPattern.hasMatch(text) && !_txVerbPattern.hasMatch(text)) {
    return const NoiseResult(reason: 'promo_or_marketing');
  }
  if (_infoPattern.hasMatch(text) && !_txVerbPattern.hasMatch(text)) {
    return const NoiseResult(reason: 'balance_or_system_info');
  }
  return null;
}
