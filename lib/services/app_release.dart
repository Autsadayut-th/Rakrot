import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

const _repo = 'Autsadayut-th/Rakrot';
const updates = MethodChannel('rakrot/updates');

class AppRelease {
  final String version;
  final String notes;
  final Uri? apk;
  final int size;

  AppRelease(this.version, this.notes, this.apk, this.size);

  static AppRelease? newer(Map<String, dynamic> data, String installed) {
    if (data['draft'] == true || data['prerelease'] == true) return null;
    final tag = data['tag_name'] as String;
    final version = tag.replaceFirst(RegExp(r'^v'), '');
    List<int> parts(String value) {
      if (!RegExp(r'^\d+\.\d+\.\d+$').hasMatch(value)) {
        throw const FormatException();
      }
      return value.split('.').map(int.parse).toList();
    }

    final a = parts(version);
    final b = parts(installed.split('+').first);
    final diff = [0, 1, 2].where((i) => a[i] != b[i]);
    if (diff.isEmpty || a[diff.first] < b[diff.first]) return null;

    final notes = ((data['body'] as String?) ?? '')
        .trim()
        .replaceAll(RegExp(r'^#{1,6} +', multiLine: true), '')
        .replaceAll('**', '');
    final base = 'https://github.com/$_repo/releases/download/$tag/';
    for (final asset in data['assets'] as List) {
      final name = asset['name'];
      if (name != 'Rakrot-v$version.apk' && name != 'app-release.apk') continue;
      if (asset['browser_download_url'] == '$base$name' &&
          asset['state'] == 'uploaded' &&
          asset['size'] is int &&
          asset['size'] > 0) {
        return AppRelease(
            version, notes, Uri.parse('$base$name'), asset['size']);
      }
    }
    return AppRelease(version, notes, null, 0);
  }

  static Future<AppRelease?> latest(String installed) async {
    final client = http.Client();
    try {
      final response = await client.get(
        Uri.https('api.github.com', '/repos/$_repo/releases/latest'),
        headers: {
          'User-Agent': 'Rakrot-Android',
          'Accept': 'application/vnd.github+json'
        },
      ).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) {
        throw const HttpException('Release unavailable');
      }
      return newer(jsonDecode(utf8.decode(response.bodyBytes)), installed);
    } finally {
      client.close();
    }
  }

  Future<void> install(
      http.Client client, void Function(double) progress) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/updates/release.apk');
    await file.parent.create(recursive: true);
    final response = await client
        .send(http.Request('GET', apk!))
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw const HttpException('Download failed');
    }
    var received = 0;
    final sink = file.openWrite();
    try {
      await sink.addStream(
          response.stream.timeout(const Duration(seconds: 30)).map((chunk) {
        received += chunk.length;
        if (received > size) throw const FormatException();
        progress(received / size);
        return chunk;
      }));
    } finally {
      await sink.close();
    }
    if (received != size) throw const FormatException();
    await updates.invokeMethod<void>('install', version);
  }
}
