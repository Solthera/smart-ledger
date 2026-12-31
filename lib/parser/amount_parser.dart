/// Extracts an Indonesian Rupiah integer amount from notification text.
int? parseRupiahAmount(String text) {
  final pattern = RegExp(
    r'(?:Rp\.?|IDR)\s*([0-9]{1,3}(?:[.,][0-9]{3})+|[0-9]+)(?:[.,]([0-9]{1,2}))?\b',
    caseSensitive: false,
  );
  final match = pattern.firstMatch(text);
  if (match == null) return null;

  final wholePart = match.group(1);
  if (wholePart == null) return null;

  final digits = wholePart.replaceAll(RegExp(r'[.,]'), '');
  final value = int.tryParse(digits);
  if (value == null || value <= 0) return null;
  return value;
}
