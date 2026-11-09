import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/color_correction.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/settings_codec.dart';

const initial = ForgeSettings(outputDir: '/docs/proxyforge');

void main() {
  group('EN-004 AC-1 SettingsCodec', () {
    test('every field round-trips through JSON', () {
      const s = ForgeSettings(
        outputDir: '/Users/me/Proxys',
        scale: Scale.x4,
        model: 'realesrgan-x4plus-anime',
        backSuffix: ' [dos]',
        skipUpscale: true,
        output: OutputKind.both,
        illustrationUpscale: 60,
        preferredLanguage: CardLanguage.ja,
        print: PrintSettings(
          paper: PaperSize.a4,
          bleed: Bleed.mm3,
          duplex: Duplex.shortEdge,
          cutMarks: CutMarks.none,
          cutLayout: CutLayout.press,
          cardMarks: CardMarks.rounded,
          backImagePath: '/cache/backs/proxy.jpg',
          backPreset: BackPreset.proxy,
          colorPreset: ColorPreset.custom,
          customMidtones: 10,
          customVibrance: 20,
        ),
      );
      final json = SettingsCodec.encode(s);
      expect(json['version'], SettingsCodec.version);
      expect(SettingsCodec.decode(json, initial: initial), s);
    });

    test('defaults and nulls round-trip too', () {
      expect(
        SettingsCodec.decode(SettingsCodec.encode(initial), initial: initial),
        initial,
      );
    });

    test('an unknown value only resets its own field', () {
      final json = SettingsCodec.encode(initial)
        ..['print'] = {
          ...(SettingsCodec.encode(initial)['print']! as Map<String, Object?>),
          'paper': 'a7',
          'bleed': 'mm3',
          'duplex': 42,
        };
      final s = SettingsCodec.decode(json, initial: initial)!;
      expect(s.print.paper, initial.print.paper);
      expect(s.print.bleed, Bleed.mm3);
      expect(s.print.duplex, initial.print.duplex);
    });

    test('missing fields keep their initial value', () {
      final s = SettingsCodec.decode({
        'version': 1,
        'output': 'zip',
      }, initial: initial)!;
      expect(s.output, OutputKind.zip);
      expect(s.outputDir, initial.outputDir);
      expect(s.print, initial.print);
    });

    test('out-of-range numbers are clamped like the setters', () {
      final s = SettingsCodec.decode({
        'version': 1,
        'illustrationUpscale': 163,
        'print': {'customMidtones': 999, 'customVibrance': -999},
      }, initial: initial)!;
      expect(s.illustrationUpscale, 100);
      final clamped = ColorCorrection.clamped(midtones: 999, vibrance: -999);
      expect(s.print.customMidtones, clamped.midtones);
      expect(s.print.customVibrance, clamped.vibrance);
      expect(
        SettingsCodec.decode({
          'version': 1,
          'illustrationUpscale': 64,
        }, initial: initial)!.illustrationUpscale,
        60,
      );
    });

    test('an unknown version or a non-object is ignored', () {
      expect(SettingsCodec.decode({'version': 99}, initial: initial), isNull);
      expect(SettingsCodec.decode('oops', initial: initial), isNull);
      expect(SettingsCodec.decode(null, initial: initial), isNull);
    });

    test(
      'FT-079 AC-5 - the preferred language is saved; unknown → English',
      () {
        final json = SettingsCodec.encode(
          initial.copyWith(preferredLanguage: CardLanguage.fr),
        );
        expect(json['preferredLanguage'], 'fr');
        expect(
          SettingsCodec.decode(json, initial: initial)!.preferredLanguage,
          CardLanguage.fr,
        );
        json['preferredLanguage'] = 'ph';
        expect(
          SettingsCodec.decode(json, initial: initial)!.preferredLanguage,
          CardLanguage.en,
        );
      },
    );

    test('FT-081 AC-7 - the Silhouette cut round-trips on A4 and A3', () {
      for (final paper in [PaperSize.a4, PaperSize.a3]) {
        final s = initial.copyWith(
          print: initial.print.copyWith(
            paper: paper,
            cutLayout: CutLayout.silhouette,
          ),
        );
        final json = SettingsCodec.encode(s);
        expect(
          (json['print']! as Map<String, Object?>)['cutLayout'],
          'silhouette',
        );
        final back = SettingsCodec.decode(json, initial: initial)!;
        expect(back.print.paper, paper);
        expect(back.print.cutLayout, CutLayout.silhouette);
      }
    });

    test('FT-081 AC-12 - former back / both cut marks are read as front', () {
      for (final former in ['back', 'both']) {
        final s = SettingsCodec.decode({
          'version': 1,
          'print': {'cutMarks': former},
        }, initial: initial)!;
        expect(s.print.cutMarks, CutMarks.front, reason: former);
      }
    });
  });
}
