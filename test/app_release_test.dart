import 'package:flutter_test/flutter_test.dart';
import 'package:rakrot/services/app_release.dart';

void main() {
  const url =
      'https://github.com/Autsadayut-th/Rakrot/releases/download/v1.10.0/Rakrot-v1.10.0.apk';
  final data = {
    'tag_name': 'v1.10.0',
    'body': '## เพิ่มระบบแจ้งเตือน',
    'assets': [
      {
        'name': 'Rakrot-v1.10.0.apk',
        'browser_download_url': url,
        'state': 'uploaded',
        'size': 500
      }
    ]
  };

  test('compares numeric versions and reads Thai notes and APK', () {
    final release = AppRelease.newer(data, '1.9.0+10')!;
    expect(release.apk.toString(), url);
    expect(release.notes, 'เพิ่มระบบแจ้งเตือน');
    expect(AppRelease.newer(data, '1.10.0'), isNull);
    expect(AppRelease.newer(data, '2.0.0'), isNull);
  });

  test('ignores draft and prerelease', () {
    for (final flag in ['draft', 'prerelease']) {
      expect(AppRelease.newer({...data, flag: true}, '1.7.0'), isNull);
    }
  });

  test('never downloads an unrelated asset', () {
    final release = AppRelease.newer({
      ...data,
      'assets': [
        {
          'name': 'Rakrot-v1.10.0.apk',
          'browser_download_url': 'https://example.com/app.apk',
          'state': 'uploaded',
          'size': 500
        }
      ]
    }, '1.7.0');
    expect(release!.apk, isNull);
  });
}
