import 'package:flutter/services.dart';

import '../shared/formatters.dart';

class BillNotificationService {
  static const _channel = MethodChannel('com.catatuang/bill_reminders');

  Future<bool> requestPermission() async {
    try {
      final res = await _channel.invokeMethod<bool>(
        'requestNotificationPermission',
      );
      return res ?? true;
    } catch (_) {
      return false;
    }
  }

  Future<void> scheduleBill({
    required int billId,
    required String title,
    required int amount,
    required DateTime dueDate,
  }) async {
    try {
      await _channel.invokeMethod<void>('scheduleBill', {
        'billId': billId,
        'title': title,
        'amountFormatted': formatRupiah(amount),
        'dueDateMillis': dueDate.millisecondsSinceEpoch,
      });
    } catch (_) {
      // No-op in headless widget tests or non-Android environments.
    }
  }

  Future<void> cancelBill(int billId) async {
    try {
      await _channel.invokeMethod<void>('cancelBill', {'billId': billId});
    } catch (_) {}
  }

  Future<void> showTestNotification({
    String title = 'Pengingat Tagihan',
    String body = 'Notifikasi pengingat tagihan Catat Uang aktif (H-3, H-1, & Hari H).',
  }) async {
    try {
      await requestPermission();
      await _channel.invokeMethod<void>('showTestNotification', {
        'title': title,
        'body': body,
      });
    } catch (_) {}
  }
}
