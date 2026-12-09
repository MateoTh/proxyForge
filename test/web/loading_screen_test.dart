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
      expect(html, contains('<html lang="fr">'));
      expect(html, contains('id="pf-boot"'));
      expect(html, contains('role="status"'));
      expect(html, contains('aria-live="polite"'));
      expect(html, contains('<svg'));
      expect(html, contains('class="pf-in"'));
      expect(html, contains('#7c5cf0'));
      expect(html, contains('class="pf-name">proxyforge<'));
      expect(
        html,
        contains(
          "Préparation de l'atelier… La première visite prend quelques "
          'secondes.',
        ),
      );
      expect(html, contains('class="pf-bar"'));
      expect(html, contains('prefers-color-scheme:dark'));
      expect(html, contains('prefers-reduced-motion'));
      expect(html, contains('#161a2b'));
      expect(html, contains('#f8f9fc'));
      expect(html, contains('1.4s'));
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
        expect(js, contains('.catch('));
        // QA : un main.dart.js absent ne rejette pas `load` (mode callback).
        expect(js, contains("addEventListener('error'"));
        expect(js, contains("tagName === 'SCRIPT'"));
      },
    );
  });
}
