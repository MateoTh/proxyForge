import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/display_language.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/settings_codec.dart';

const initial = ForgeSettings(outputDir: '/docs/proxyforge');

void main() {
  group('FT-129 AC-2 displayLanguage in SettingsCodec', () {
    test('defaults to null: follow the system', () {
      expect(initial.displayLanguage, isNull);
    });

    test('a chosen language round-trips', () {
      for (final l in DisplayLanguage.values) {
        final s = initial.copyWith(displayLanguage: l);
        final json = SettingsCodec.encode(s);
        expect(json['displayLanguage'], l.code);
        expect(SettingsCodec.decode(json, initial: initial), s);
      }
    });

    test('no choice is written as null and read back as null', () {
      final json = SettingsCodec.encode(initial);
      expect(json['displayLanguage'], isNull);
      expect(
        SettingsCodec.decode(json, initial: initial)!.displayLanguage,
        isNull,
      );
    });

    test('an old file without the key follows the system', () {
      final json = SettingsCodec.encode(
        initial.copyWith(displayLanguage: DisplayLanguage.en),
      )..remove('displayLanguage');
      expect(
        SettingsCodec.decode(json, initial: initial)!.displayLanguage,
        isNull,
      );
    });

    test('an unknown or malformed value follows the system', () {
      for (final bad in <Object?>['de', 42, true, '']) {
        final json = SettingsCodec.encode(initial)..['displayLanguage'] = bad;
        expect(
          SettingsCodec.decode(json, initial: initial)!.displayLanguage,
          isNull,
          reason: '$bad',
        );
      }
    });

    test('copyWith keeps the language when it is not given', () {
      final s = initial.copyWith(displayLanguage: DisplayLanguage.en);
      expect(s.copyWith(outputDir: '/x').displayLanguage, DisplayLanguage.en);
      expect(s, isNot(initial));
    });
  });
}
