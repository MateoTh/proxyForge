import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/card_details.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/ports/scan_source.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';

/// FT-084 AC-2 : l'image grande (`large`) et les détails suivent la vignette
/// dans les huit copieurs de `PreviewCard` ; le scan Gatherer passe par
/// `sharpened`, le design par `withDesign`, le retour par `withoutDesign`.

final _front = CardFace(
  side: FaceSide.front,
  imageUrl: Uri.parse('https://c/png/front/mom-241.png'),
);
final _back = CardFace(
  side: FaceSide.back,
  imageUrl: Uri.parse('https://c/png/back/mom-241.png'),
);
const _details = CardDetails(
  faceNames: ['Invasion of Tolvada', 'The Broken Sky'],
  faceArtists: ['Artiste recto', 'Artiste verso'],
  artist: 'Artiste recto',
  setName: 'March of the Machine',
  releaseYear: 2023,
);

final _tolvada = PreviewCard(
  key: const CardKey('mom-241'),
  originalKey: const CardKey('mom-241'),
  name: 'Invasion of Tolvada // The Broken Sky',
  set: 'mom',
  number: '241',
  qty: 2,
  dfc: true,
  thumbnailUrl: Uri.parse('https://c/normal/front/mom-241.jpg'),
  backThumbnailUrl: Uri.parse('https://c/normal/back/mom-241.jpg'),
  oracleId: 'OT',
  large: [_front, _back],
  details: _details,
);

final _design = Design(
  id: 'd1',
  name: 'Mon Tolvada',
  oracleId: 'OT',
  cardName: 'Invasion of Tolvada',
  createdAt: DateTime(2026, 12, 7),
  frontPath: '/designs/d1-front.png',
  size: const ImageSize(744, 1039),
);

void main() {
  group('FT-084 AC-2 — copieurs', () {
    test('largeOf reads each face', () {
      expect(_tolvada.largeOf(FaceSide.front), _front);
      expect(_tolvada.largeOf(FaceSide.back), _back);
    });

    test('withQty, withExplicitLang, onOwnLine, mergedWith keep large and '
        'details', () {
      for (final c in [
        _tolvada.withQty(1),
        _tolvada.withExplicitLang(CardLanguage.fr),
        _tolvada.onOwnLine(1),
        _tolvada.mergedWith(_tolvada),
      ]) {
        expect(c.large, [_front, _back]);
        expect(c.details, _details);
      }
    });

    test('sharpened without scan keeps the Scryfall image', () {
      final c = _tolvada.sharpened();
      expect(c.large, [_front, _back]);
      expect(c.details, _details);
    });

    test('sharpened with a Gatherer scan shows the scan', () {
      final scan = Scan(
        front: Uri.parse('https://gatherer/front.png'),
        back: Uri.parse('https://gatherer/back.png'),
      );
      final c = _tolvada.sharpened(scan: scan);
      expect(c.lowRes, isFalse);
      expect(c.largeOf(FaceSide.front)!.imageUrl, scan.front);
      expect(c.largeOf(FaceSide.front)!.source, CardFace.gatherer);
      expect(c.largeOf(FaceSide.back)!.imageUrl, scan.back);
      expect(c.details, _details);
    });

    test('withDesign shows the design front, the Scryfall back without '
        'a custom back', () {
      final c = _tolvada.withDesign(_design);
      expect(c.largeOf(FaceSide.front)!.imageUrl, Uri.file(_design.frontPath));
      expect(c.largeOf(FaceSide.front)!.source, CardFace.design);
      expect(c.largeOf(FaceSide.back), _back);
      expect(c.details, _details);
    });

    test('withDesign with a custom back shows it', () {
      final d = Design(
        id: 'd2',
        name: 'Mon Tolvada RV',
        oracleId: 'OT',
        cardName: 'Invasion of Tolvada',
        createdAt: DateTime(2026, 12, 7),
        frontPath: '/designs/d2-front.png',
        backPath: '/designs/d2-back.png',
        size: const ImageSize(744, 1039),
      );
      final c = _tolvada.withDesign(d);
      expect(
        c.largeOf(FaceSide.back)!.imageUrl,
        Uri.file('/designs/d2-back.png'),
      );
      expect(c.largeOf(FaceSide.back)!.source, CardFace.design);
    });

    test('withoutDesign restores the Scryfall large image', () {
      final c = _tolvada.withDesign(_design).withoutDesign();
      expect(c.large, [_front, _back]);
      expect(c.details, _details);
    });

    test('withPrinting takes the large image and details of the new '
        'printing', () {
      final front = CardFace(
        side: FaceSide.front,
        imageUrl: Uri.parse('https://c/png/front/moc-1.png'),
      );
      const details = CardDetails(setName: 'Other', releaseYear: 2024);
      final c = _tolvada.withPrinting(
        set: 'moc',
        number: '1',
        thumbnailUrl: Uri.parse('https://c/normal/front/moc-1.jpg'),
        large: [front],
        details: details,
      );
      expect(c.large, [front]);
      expect(c.details, details);
    });
  });
}
