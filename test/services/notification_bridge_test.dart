import 'package:flutter_test/flutter_test.dart';
import 'package:catat_uang/services/notification_bridge.dart';

void main() {
  test('fromMap parses payload with defaults', () {
    final e = RawNotificationEvent.fromMap({
      'packageName': 'com.bca',
      'title': 'BCA mobile',
      'text': 'Transaksi Rp45.000',
      'timestamp': 1798500000000,
    });
    expect(e.packageName, 'com.bca');
    expect(e.title, 'BCA mobile');
    expect(e.text, 'Transaksi Rp45.000');
    expect(e.timestamp.millisecondsSinceEpoch, 1798500000000);
  });

  test('fromMap tolerates missing fields', () {
    final e = RawNotificationEvent.fromMap({});
    expect(e.packageName, '');
    expect(e.text, '');
  });
}
