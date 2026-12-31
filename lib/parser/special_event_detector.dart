import 'amount_parser.dart';
import 'parse_result.dart';
import 'parser_engine.dart';

sealed class SpecialNotifEvent {
  const SpecialNotifEvent();
}

class FailedPaymentEvent extends SpecialNotifEvent {
  final int? amount;
  final String? merchant;

  const FailedPaymentEvent({this.amount, this.merchant});
}

class RefundEvent extends SpecialNotifEvent {
  final int? amount;
  final String? merchant;

  const RefundEvent({this.amount, this.merchant});
}

class BillDueEvent extends SpecialNotifEvent {
  final String title;
  final int amount;
  final DateTime dueDate;

  const BillDueEvent({
    required this.title,
    required this.amount,
    required this.dueDate,
  });
}

final _failedPattern = RegExp(
  r'\b(pembayaran gagal|transaksi gagal|tidak berhasil|gagal diproses|ditolak|dibatalkan)\b',
  caseSensitive: false,
);

final _refundPattern = RegExp(
  r'\b(dana kembali|pengembalian dana|uang kembali|refund)\b',
  caseSensitive: false,
);

final _billPattern = RegExp(r'\btagihan\b', caseSensitive: false);
final _duePattern = RegExp(
  r'\b(jatuh tempo|bayar sebelum|akan berakhir)\b',
  caseSensitive: false,
);

SpecialNotifEvent? detectSpecialEvent(RawNotificationInput input) {
  final text = input.combinedText;
  final amount = parseRupiahAmount(text);
  final merchant = ParserEngine.extractMerchant(text);

  if (_failedPattern.hasMatch(text)) {
    return FailedPaymentEvent(amount: amount, merchant: merchant);
  }
  if (_refundPattern.hasMatch(text)) {
    return RefundEvent(amount: amount, merchant: merchant);
  }
  if (_billPattern.hasMatch(text) && _duePattern.hasMatch(text) && amount != null) {
    final title = merchant ??
        (input.title.isNotEmpty
            ? input.title
            : ParserEngine.appDisplayName(input.packageName));
    return BillDueEvent(
      title: title,
      amount: amount,
      dueDate: input.timestamp.add(const Duration(days: 7)),
    );
  }
  return null;
}
