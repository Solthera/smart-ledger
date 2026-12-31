import 'package:flutter/services.dart';

class RawNotificationEvent {
  final String? deliveryId;
  final String packageName;
  final String title;
  final String text;
  final DateTime timestamp;

  const RawNotificationEvent({
    this.deliveryId,
    required this.packageName,
    required this.title,
    required this.text,
    required this.timestamp,
  });

  static RawNotificationEvent fromMap(Map<Object?, Object?> map) {
    return RawNotificationEvent(
      deliveryId: map['deliveryId'] as String?,
      packageName: (map['packageName'] as String?) ?? '',
      title: (map['title'] as String?) ?? '',
      text: (map['text'] as String?) ?? '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        (map['timestamp'] as num?)?.toInt() ?? 0,
      ),
    );
  }
}

class NotificationBridge {
  static const _methodChannel = MethodChannel('com.catatuang/bridge');
  static const _eventChannel = EventChannel('com.catatuang/notifications');
  static const _sharedImageChannel = EventChannel(
    'com.catatuang/shared_images',
  );

  Future<bool> isNotificationAccessEnabled() async {
    final result = await _methodChannel.invokeMethod<bool>(
      'isNotificationAccessEnabled',
    );
    return result ?? false;
  }

  Future<void> openNotificationAccessSettings() async {
    await _methodChannel.invokeMethod<void>('openNotificationAccessSettings');
  }

  Future<void> acknowledge(String id) =>
      _methodChannel.invokeMethod<void>('acknowledge', id);

  Future<List<String>> getMonitoredPackages() async {
    final list = await _methodChannel.invokeMethod<List<Object?>>(
      'getMonitoredPackages',
    );
    return list?.whereType<String>().toList() ?? [];
  }

  Future<void> setMonitoredPackages(List<String> packages) =>
      _methodChannel.invokeMethod<void>('setMonitoredPackages', packages);

  Future<bool> isGmailBankCaptureEnabled() async {
    final enabled = await _methodChannel.invokeMethod<bool>(
      'isGmailBankCaptureEnabled',
    );
    return enabled ?? true;
  }

  Future<void> setGmailBankCaptureEnabled(bool enabled) =>
      _methodChannel.invokeMethod<void>('setGmailBankCaptureEnabled', enabled);

  Future<String?> consumeInitialSharedImage() =>
      _methodChannel.invokeMethod<String>('consumeInitialSharedImage');

  Stream<RawNotificationEvent> get events {
    return _eventChannel.receiveBroadcastStream().map(
      (e) => RawNotificationEvent.fromMap(e as Map<Object?, Object?>),
    );
  }

  Stream<String> get sharedImages {
    return _sharedImageChannel
        .receiveBroadcastStream()
        .where((e) => e is String && e.isNotEmpty)
        .cast<String>();
  }
}
