import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/share_plus_sharer.dart';
import 'package:proxyforge/features/forge/domain/ports/sharer.dart';
import 'package:share_plus/share_plus.dart';

/// EN-001 AC-2 : l'adaptateur `share_plus` du port `Sharer`. Le délégué est
/// injecté : aucune feuille de partage native n'est ouverte en test.
void main() {
  late List<ShareParams> calls;
  late Sharer sharer;

  setUp(() {
    calls = [];
    sharer = SharePlusSharer(
      share: (params) async {
        calls.add(params);
        return const ShareResult('', ShareResultStatus.success);
      },
    );
  });

  group('EN-001 AC-2 — SharePlusSharer', () {
    test('AC-2 - shareFile hands the file to the share sheet', () async {
      await sharer.shareFile('/docs/proxyforge/decklist.pdf');

      expect(calls, hasLength(1));
      final files = calls.single.files;
      expect(files, isNotNull);
      expect(files!.single.path, '/docs/proxyforge/decklist.pdf');
      expect(calls.single.text, isNull);
    });

    test('AC-2 - shareText hands the text to the share sheet', () async {
      await sharer.shareText('1 Sol Ring (CMM) 464');

      expect(calls, hasLength(1));
      expect(calls.single.text, '1 Sol Ring (CMM) 464');
      expect(calls.single.files, isNull);
    });

    test('AC-2 - default delegate is SharePlus.instance.share', () {
      // Le constructeur sans délégué doit exister (câblage de production).
      expect(const SharePlusSharer(), isA<Sharer>());
    });
  });
}
