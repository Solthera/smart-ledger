import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

class AppUpdateInfo {
  final String latestVersion;
  final String currentVersion;
  final String apkUrl;
  final String notes;

  const AppUpdateInfo({
    required this.latestVersion,
    required this.currentVersion,
    required this.apkUrl,
    required this.notes,
  });
}

class AppUpdateService {
  static const defaultUpdateRepo = 'Solthera/smart-ledger';
  static const _channel = MethodChannel('com.catatuang/app_updater');

  Future<String> getCurrentVersion() async {
    try {
      final v = await _channel.invokeMethod<String>('getVersionName');
      if (v != null && v.trim().isNotEmpty) return v.trim();
    } catch (_) {}
    return '1.0.0';
  }

  /// Accepts either "owner/repo" (GitHub Releases) or a full https:// URL.
  static String normalizeSourceUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final clean = trimmed.replaceAll(RegExp(r'^/+|/+$'), '');
    if (clean.contains('/') && !clean.contains(' ')) {
      return 'https://api.github.com/repos/$clean/releases/latest';
    }
    return trimmed;
  }

  static bool isNewerVersion(String current, String latest) {
    List<int> parse(String v) {
      final cleaned = v.trim().replaceFirst(RegExp(r'^[vV]'), '').split('+').first;
      return cleaned
          .split('.')
          .map((p) => int.tryParse(p.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
          .toList();
    }

    final a = parse(current);
    final b = parse(latest);
    final maxLen = a.length > b.length ? a.length : b.length;
    for (var i = 0; i < maxLen; i++) {
      final va = i < a.length ? a[i] : 0;
      final vb = i < b.length ? b[i] : 0;
      if (vb > va) return true;
      if (vb < va) return false;
    }
    return false;
  }

  static AppUpdateInfo? parseManifestJson(
    Map<String, dynamic> json, {
    required String currentVersion,
  }) {
    // Format 1: Custom version.json { "version": "1.1.0", "apk_url": "...", "notes": "..." }
    if (json['version'] is String && json['apk_url'] is String) {
      final latest = (json['version'] as String).trim();
      final apkUrl = (json['apk_url'] as String).trim();
      final notes = (json['notes'] as String?)?.trim() ?? '';
      if (apkUrl.isEmpty || !isNewerVersion(currentVersion, latest)) {
        return null;
      }
      return AppUpdateInfo(
        latestVersion: latest.replaceFirst(RegExp(r'^[vV]'), ''),
        currentVersion: currentVersion,
        apkUrl: apkUrl,
        notes: notes,
      );
    }

    // Format 2: GitHub Releases API (/repos/{owner}/{repo}/releases/latest)
    if (json['tag_name'] is String && json['assets'] is List) {
      final tag = (json['tag_name'] as String).trim();
      final assets = json['assets'] as List;
      String? apkUrl;
      for (final asset in assets) {
        if (asset is Map &&
            asset['name'] is String &&
            (asset['name'] as String).toLowerCase().endsWith('.apk') &&
            asset['browser_download_url'] is String) {
          apkUrl = (asset['browser_download_url'] as String).trim();
          break;
        }
      }
      if (apkUrl == null ||
          apkUrl.isEmpty ||
          !isNewerVersion(currentVersion, tag)) {
        return null;
      }
      return AppUpdateInfo(
        latestVersion: tag.replaceFirst(RegExp(r'^[vV]'), ''),
        currentVersion: currentVersion,
        apkUrl: apkUrl,
        notes: (json['body'] as String?)?.trim() ?? '',
      );
    }

    return null;
  }

  Future<AppUpdateInfo?> checkForUpdate(String sourceInput) async {
    final url = normalizeSourceUrl(sourceInput);
    if (url.isEmpty) return null;
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme) return null;

    final current = await getCurrentVersion();
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final req = await client.getUrl(uri);
      req.headers.set('User-Agent', 'CatatUang-Android/$current');
      req.headers.set('Accept', 'application/json');
      final res = await req.close().timeout(const Duration(seconds: 12));
      if (res.statusCode < 200 || res.statusCode >= 300) return null;
      final body = await res.transform(utf8.decoder).join();
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) return null;
      return parseManifestJson(decoded, currentVersion: current);
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  Future<bool> downloadAndInstall(String apkUrl) async {
    final ok = await _channel.invokeMethod<bool>('downloadAndInstall', {
      'url': apkUrl,
    });
    return ok ?? false;
  }
}
