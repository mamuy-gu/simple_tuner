import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('web manifest describes a dark Russian standalone PWA', () {
    final manifest = jsonDecode(File('web/manifest.json').readAsStringSync()) as Map<String, dynamic>;

    expect(manifest['name'], 'Тюнер');
    expect(manifest['short_name'], 'Тюнер');
    expect(manifest['display'], 'standalone');
    expect(manifest['background_color'], '#0B0D12');
    expect(manifest['theme_color'], '#0B0D12');
    expect(manifest['lang'], 'ru');

    final icons = manifest['icons'] as List<dynamic>;
    expect(icons, isNotEmpty);
    for (final icon in icons) {
      final source = (icon as Map<String, dynamic>)['src'] as String;
      expect(File('web/$source').existsSync(), isTrue, reason: source);
    }
  });
}
