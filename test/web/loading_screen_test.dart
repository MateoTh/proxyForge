import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// FT-089 AC-8 : écran de chargement en HTML / CSS pur dans `web/index.html`,
/// retiré au premier rendu par `web/flutter_bootstrap.js`.
void main() {
  final html = File('web/index.html').readAsStringSync();
  final bootstrapFile = File('web/flutter_bootstrap.js');

  String withoutComments(String s) => s
      .replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '')
      .replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '');

  group('FT-089 AC-8 — index.html', () {
    test('AC-8 - index.html carries the loading screen', () {
      // FT-130 : anglais par défaut, français si le navigateur le demande.
      expect(html, contains('<html lang="en">'));
      expect(html, contains('id="pf-boot"'));
      expect(html, contains('role="status"'));
      expect(html, contains('aria-live="polite"'));
      expect(html, contains('<svg'));
      expect(html, contains('class="pf-name">proxyforge<'));
      expect(
        html,
        contains(
          '<p class="pf-msg">Setting up the workshop… The first visit takes '
          'a few seconds.</p>',
        ),
      );
      expect(html, contains('class="pf-bar"'));
      expect(html, contains('prefers-color-scheme:dark'));
      expect(html, contains('prefers-reduced-motion'));
      expect(html, contains('1.4s'));
    });

    // FT-130 : même règle que `resolveDisplayLanguage`, avant que Flutter
    // démarre : la première langue connue du navigateur, sinon l'anglais.
    test('FT-130 - The loading screen follows the browser language', () {
      final body = html.substring(html.indexOf('<body>'));
      final script = RegExp(
        r'<script>(.*?)</script>',
        dotAll: true,
      ).firstMatch(body);
      expect(script, isNotNull);
      final js = script!.group(1)!;
      expect(js, contains('navigator.languages'));
      expect(js, contains("documentElement.lang = 'fr'"));
      expect(
        js,
        contains(
          "Préparation de l'atelier… La première visite prend quelques "
          'secondes.',
        ),
      );
      // Avant le chargement de Flutter : pas de texte qui change à l'écran.
      expect(
        body.indexOf('<script>'),
        lessThan(body.indexOf('flutter_bootstrap.js" async')),
      );
    });

    // FT-091 AC-7 : identité Forge sur l'écran de chargement.
    test('AC-7 - The loading screen draws the Forge mark', () {
      final svg = RegExp(
        r'<svg[^>]*>(.*?)</svg>',
        dotAll: true,
      ).firstMatch(html)!.group(1)!;
      expect(html, contains('viewBox="0 0 64 64" width="56" height="56"'));
      final rects = RegExp(r'<rect([^>]*)/?>').allMatches(svg).toList();
      expect(rects, hasLength(9), reason: 'grille 3 × 3, sans tuile de fond');
      String? attr(String tag, String name) =>
          RegExp('$name="([^"]*)"').firstMatch(tag)?.group(1);
      const xs = ['4', '24', '44'], ys = ['4', '24', '44'];
      final seen = <String>{};
      for (final m in rects) {
        final t = m.group(1)!;
        expect(attr(t, 'width'), '16');
        expect(attr(t, 'height'), '16');
        expect(attr(t, 'rx'), anyOf(isNull, '0'));
        expect(xs, contains(attr(t, 'x')));
        expect(ys, contains(attr(t, 'y')));
        seen.add('${attr(t, 'x')},${attr(t, 'y')}');
        final centre = attr(t, 'x') == '24' && attr(t, 'y') == '24';
        if (centre) {
          expect(t, contains('class="pf-ac"'));
        } else {
          expect(t, isNot(contains('pf-ac')));
        }
      }
      expect(seen, hasLength(9));
      // Le centre en orange ; les huit autres à l'encre, selon le thème.
      expect(html, contains('.pf-ac{fill:#ff8c1a}'));
    });

    test(
      'AC-7 - The loading screen uses the Forge colours, square corners',
      () {
        final css = RegExp(
          r'<style>(.*?)</style>',
          dotAll: true,
        ).firstMatch(html)!.group(1)!;
        final dark = RegExp(
          r'@media \(prefers-color-scheme:dark\)\{(.*?)\}\}',
          dotAll: true,
        ).firstMatch(css)!.group(1)!;
        final light = css.replaceAll(dark, '');
        // Clair : fond #e9e3d8, texte #14110d ; barre orange sur #ded6c8.
        expect(light, contains('background:#e9e3d8'));
        expect(light, contains('color:#14110d'));
        expect(light, contains('background:#ded6c8'));
        expect(light, contains('background:#ff8c1a'));
        // Sombre : fond #0e0d0b, texte #f3eee4 ; piste #24211c.
        expect(dark, contains('background:#0e0d0b'));
        expect(dark, contains('color:#f3eee4'));
        expect(dark, contains('background:#24211c'));
        // Carrés de la marque (logo/icons/web/chargement-56-*.svg) : encre
        // #0e0d0b en clair, papier de planche #f2ede4 en sombre.
        expect(light, contains('.pf-c{fill:#0e0d0b}'));
        expect(dark, contains('.pf-c{fill:#f2ede4}'));
        // Rayons 0 partout.
        for (final m in RegExp(r'border-radius:([^;}]*)').allMatches(css)) {
          expect(m.group(1)!.trim(), '0');
        }
        for (final m in RegExp(r'rx="([^"]*)"').allMatches(html)) {
          expect(m.group(1), '0');
        }
        // Plus rien de FT-038.
        for (final old in ['#7c5cf0', '#161a2b', '#f8f9fc', '#303441']) {
          expect(html.toLowerCase(), isNot(contains(old)), reason: old);
        }
        // Texte système : l'écran s'affiche avant les polices de l'app.
        expect(css, contains('system-ui'));
      },
    );

    test('AC-7 - Two theme-color metas follow the colour scheme', () {
      expect(
        html,
        contains(
          '<meta name="theme-color" media="(prefers-color-scheme: light)" '
          'content="#E9E3D8">',
        ),
      );
      expect(
        html,
        contains(
          '<meta name="theme-color" media="(prefers-color-scheme: dark)" '
          'content="#0E0D0B">',
        ),
      );
    });

    test('AC-7 - The manifest uses the Forge ink', () {
      final manifest = jsonDecode(
        File('web/manifest.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      // § Logo : la tuile d'encre des icônes PWA sert d'écran d'ouverture.
      expect(manifest['theme_color'], '#0E0D0B');
      expect(manifest['background_color'], '#0E0D0B');
    });

    test('AC-8 - No external resource', () {
      final code = withoutComments(html);
      expect(RegExp(r'https?://').hasMatch(code), isFalse);
      expect(code, isNot(contains('fonts.googleapis')));
      expect(
        RegExp(r'<link[^>]+font', caseSensitive: false).hasMatch(code),
        isFalse,
      );
      expect(code, contains('flutter_bootstrap.js'));
      expect(code, contains(r'$FLUTTER_BASE_HREF'));
    });
  });

  group('FT-089 AC-8 — flutter_bootstrap.js', () {
    test('AC-8 - The bootstrap keeps the standard template', () {
      expect(bootstrapFile.existsSync(), isTrue);
      final js = bootstrapFile.readAsStringSync();
      expect(js, contains('{{flutter_js}}'));
      expect(js, contains('{{flutter_build_config}}'));
      expect(js, contains('{{flutter_service_worker_version}}'));
      expect(js, contains('_flutter.loader.load'));
      expect(js, contains('initializeEngine'));
      expect(js, contains('runApp'));
    });

    test(
      'AC-8 - The loader goes away on the first frame, or explains a failure',
      () {
        final js = bootstrapFile.readAsStringSync();
        expect(js, contains("'flutter-first-frame'"));
        expect(js, contains('pf-boot'));
        expect(js, contains('.remove()'));
        expect(
          js,
          contains(
            "proxyforge n'a pas pu démarrer dans ce navigateur. Rechargez la "
            'page, ou essayez un navigateur à jour.',
          ),
        );
        // FT-130 : l'échec se dit dans la langue de la page.
        expect(js, contains("document.documentElement.lang === 'fr'"));
        expect(
          js,
          contains(
            'proxyforge couldn’t start in this browser. Reload the page, or '
            'try an up-to-date browser.',
          ),
        );
        expect(js, contains('.catch('));
        // QA : un main.dart.js absent ne rejette pas `load` (mode callback).
        expect(js, contains("addEventListener('error'"));
        expect(js, contains("tagName === 'SCRIPT'"));
      },
    );
  });
}
