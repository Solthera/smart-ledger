import 'package:flutter_test/flutter_test.dart';
import 'package:catat_uang/services/app_update_service.dart';

void main() {
  test('isNewerVersion compares semver correctly', () {
    expect(AppUpdateService.isNewerVersion('1.0.0', '1.0.1'), isTrue);
    expect(AppUpdateService.isNewerVersion('1.0.0', 'v1.2.0'), isTrue);
    expect(AppUpdateService.isNewerVersion('1.2.0', '1.2.0'), isFalse);
    expect(AppUpdateService.isNewerVersion('1.2.0', '1.1.9'), isFalse);
  });

  test('normalizeSourceUrl converts owner/repo shorthand to GitHub Releases API', () {
    expect(
      AppUpdateService.normalizeSourceUrl('farel/catat-uang'),
      'https://api.github.com/repos/farel/catat-uang/releases/latest',
    );
    expect(
      AppUpdateService.normalizeSourceUrl(
        'https://github.com/Solthera/smart-ledger/releases',
      ),
      'https://api.github.com/repos/Solthera/smart-ledger/releases/latest',
    );
    expect(
      AppUpdateService.normalizeSourceUrl('https://example.com/version.json'),
      'https://example.com/version.json',
    );
  });

  test('parseManifestJson parses GitHub Releases and custom version.json', () {
    final gh = AppUpdateService.parseManifestJson(
      {
        'tag_name': 'v1.1.0',
        'body': 'Perbaikan bug dan fitur baru',
        'assets': [
          {
            'name': 'app-release.apk',
            'browser_download_url': 'https://github.com/farel/catat-uang/releases/download/v1.1.0/app-release.apk',
          },
        ],
      },
      currentVersion: '1.0.0',
    );
    expect(gh, isNotNull);
    expect(gh!.latestVersion, '1.1.0');
    expect(gh.apkUrl, endsWith('app-release.apk'));

    final custom = AppUpdateService.parseManifestJson(
      {
        'version': '1.2.0',
        'apk_url': 'https://cdn.example.com/catat-uang.apk',
        'notes': 'Update cepat',
      },
      currentVersion: '1.1.0',
    );
    expect(custom, isNotNull);
    expect(custom!.latestVersion, '1.2.0');
    expect(custom.notes, 'Update cepat');

    final same = AppUpdateService.parseManifestJson(
      {
        'version': '1.0.0',
        'apk_url': 'https://cdn.example.com/catat-uang.apk',
      },
      currentVersion: '1.0.0',
    );
    expect(same, isNull);
  });
}
