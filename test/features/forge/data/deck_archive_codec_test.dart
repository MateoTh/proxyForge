import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:proxyforge/features/forge/data/deck_archive_codec.dart';
import 'package:proxyforge/features/forge/domain/deck_archive/deck_archive.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';

const games = {
  GameId.magic,
  GameId.pokemon,
  GameId.lorcana,
  GameId.yugioh,
  GameId.riftbound,
};

/// Image au format carte (63:88) d'une couleur donnée.
Uint8List card({int r = 200, int w = 126, int h = 176, bool jpeg = false}) {
  final image = img.Image(width: w, height: h)..clear(img.ColorRgb8(r, 40, 90));
  return jpeg ? img.encodeJpg(image) : img.encodePng(image, level: 1);
}

Uint8List zipOf(Map<String, List<int>> entries) {
  final archive = Archive();
  entries.forEach(
    (name, bytes) => archive.addFile(ArchiveFile.bytes(name, bytes)),
  );
  return ZipEncoder().encodeBytes(archive);
}

Map<String, Object?> designJson(
  String name, {
  String front = 'designs/1-front.png',
  String? back,
  String identity = 'oracle-sol',
  String cardName = 'Sol Ring',
}) => {
  'name': name,
  'identity': identity,
  'cardName': cardName,
  'front': front,
  'back': back,
  'width': 126,
  'height': 176,
};

List<int> manifestOf({
  Object? format = 'proxyforge-deck',
  Object? version = 1,
  Object? game = 'magic',
  Object? designs = const <Object?>[],
  Map<String, Object?> extra = const {},
}) => utf8.encode(
  jsonEncode({
    'format': format,
    'version': version,
    'app': '0.1.5',
    'game': game,
    'createdAt': '2026-12-11T14:00:00Z',
    'decklist': 'decklist.txt',
    'designs': designs,
    ...extra,
  }),
);

/// Un ZIP valide avec « Or » sur Sol Ring, que chaque test abîme.
Map<String, List<int>> validEntries({
  String decklist = '1 Sol Ring (C17) 223 [perso: Or]\n',
}) => {
  'manifest.json': manifestOf(designs: [designJson('Or')]),
  'decklist.txt': utf8.encode(decklist),
  'designs/1-front.png': card(),
};

DeckArchive decode(
  Uint8List zip, {
  DeckArchiveLimits limits = const DeckArchiveLimits(),
}) => decodeDeckArchive(zip, games: games, limits: limits);

Matcher fails(DeckArchiveError error) =>
    throwsA(isA<DeckArchiveException>().having((e) => e.error, 'error', error));

/// Réécrit la taille décompressée **déclarée** de chaque entrée (en-têtes
/// locaux et répertoire central) : un ZIP qui ment sur ses tailles.
Uint8List lieAboutSizes(Uint8List zip, int declared) {
  final out = Uint8List.fromList(zip);
  final data = ByteData.sublistView(out);
  for (var i = 0; i + 30 < out.length; i++) {
    final sig = data.getUint32(i, Endian.little);
    if (sig == 0x04034b50) data.setUint32(i + 22, declared, Endian.little);
    if (sig == 0x02014b50) data.setUint32(i + 24, declared, Endian.little);
  }
  return out;
}

bool samePixels(Uint8List a, Uint8List b) {
  final x = img.decodeImage(a)!;
  final y = img.decodeImage(b)!;
  if (x.width != y.width || x.height != y.height) return false;
  for (var j = 0; j < x.height; j++) {
    for (var i = 0; i < x.width; i++) {
      final p = x.getPixel(i, j);
      final q = y.getPixel(i, j);
      if (p.r != q.r || p.g != q.g || p.b != q.b || p.a != q.a) return false;
    }
  }
  return true;
}

bool isPng(Uint8List b) =>
    b.length > 8 &&
    b[0] == 0x89 &&
    b[1] == 0x50 &&
    b[2] == 0x4e &&
    b[3] == 0x47;

void main() {
  group('FT-121 AC-1 — encodeDeckArchive', () {
    final deck = DeckArchive(
      game: GameId.magic,
      decklist:
          '1 Sol Ring (C17) 223 [perso: Or]\n'
          '1 Invasion of Tolvada (MOM) 241 [perso: Tolvada nuit]\n',
      designs: [
        ArchivedDesign(
          name: 'Or',
          identity: 'oracle-sol',
          cardName: 'Sol Ring',
          front: card(r: 10),
          size: const ImageSize(126, 176),
        ),
        ArchivedDesign(
          name: 'Tolvada nuit',
          identity: 'oracle-tolvada',
          cardName: 'Invasion of Tolvada',
          front: card(r: 20),
          back: card(r: 30),
          size: const ImageSize(126, 176),
        ),
      ],
      app: '0.1.5',
      createdAt: DateTime.utc(2026, 12, 11, 14),
    );

    test('AC-1 - writes manifest, decklist and one PNG per custom face', () {
      final archive = ZipDecoder().decodeBytes(encodeDeckArchive(deck));
      final names = [for (final f in archive.files) f.name];
      expect(names.first, 'manifest.json');
      expect(names.toSet(), {
        'manifest.json',
        'decklist.txt',
        'designs/1-front.png',
        'designs/2-front.png',
        'designs/2-back.png',
      });
      final manifest = jsonDecode(
        utf8.decode(archive.findFile('manifest.json')!.content),
      ) as Map<String, Object?>;
      expect(manifest['format'], 'proxyforge-deck');
      expect(manifest['version'], 1);
      expect(manifest['game'], 'magic');
      expect(manifest['app'], '0.1.5');
      expect(manifest['createdAt'], '2026-12-11T14:00:00.000Z');
      expect(manifest['decklist'], 'decklist.txt');
      expect(manifest['designs'], [
        {
          'name': 'Or',
          'identity': 'oracle-sol',
          'cardName': 'Sol Ring',
          'front': 'designs/1-front.png',
          'back': null,
          'width': 126,
          'height': 176,
        },
        {
          'name': 'Tolvada nuit',
          'identity': 'oracle-tolvada',
          'cardName': 'Invasion of Tolvada',
          'front': 'designs/2-front.png',
          'back': 'designs/2-back.png',
          'width': 126,
          'height': 176,
        },
      ]);
      expect(
        utf8.decode(archive.findFile('decklist.txt')!.content),
        deck.decklist,
      );
      expect(
        archive.findFile('designs/2-back.png')!.content,
        deck.designs[1].back,
      );
    });

    test('AC-1 - reads back what it wrote', () {
      final read = decode(encodeDeckArchive(deck));
      expect(read.game, GameId.magic);
      expect(read.decklist, deck.decklist);
      expect(read.app, '0.1.5');
      expect(read.createdAt, DateTime.utc(2026, 12, 11, 14));
      expect([for (final d in read.designs) d.name], ['Or', 'Tolvada nuit']);
      final tolvada = read.designs[1];
      expect(tolvada.identity, 'oracle-tolvada');
      expect(tolvada.cardName, 'Invasion of Tolvada');
      expect(tolvada.size, const ImageSize(126, 176));
      expect(samePixels(tolvada.front, deck.designs[1].front), isTrue);
      expect(samePixels(tolvada.back!, deck.designs[1].back!), isTrue);
      expect(read.designs[0].back, isNull);
    });

    test('AC-1 - every game is written by its name', () {
      for (final game in games) {
        final read = decode(
          encodeDeckArchive(
            DeckArchive(game: game, decklist: '1 X\n', designs: const []),
          ),
        );
        expect(read.game, game);
      }
    });
  });

  group('FT-121 AC-4 — deck without custom design', () {
    test('AC-4 - only manifest and decklist, read back empty', () {
      const deck = DeckArchive(
        game: GameId.pokemon,
        decklist: '3 Charizard ex OBF 125\n',
        designs: [],
      );
      final zip = encodeDeckArchive(deck);
      final names = [
        for (final f in ZipDecoder().decodeBytes(zip).files) f.name,
      ];
      expect(names.toSet(), {'manifest.json', 'decklist.txt'});
      final read = decode(zip);
      expect(read.game, GameId.pokemon);
      expect(read.decklist, deck.decklist);
      expect(read.designs, isEmpty);
    });
  });

  group('FT-121 AC-5 — a received ZIP is untrusted', () {
    test('AC-5 - a valid ZIP is accepted', () {
      final read = decode(zipOf(validEntries()));
      expect(read.designs.single.name, 'Or');
    });

    test('AC-5 - not a ZIP', () {
      expect(
        () => decode(Uint8List.fromList(utf8.encode('4 Lightning Bolt'))),
        fails(DeckArchiveError.notZip),
      );
      expect(() => decode(Uint8List(0)), fails(DeckArchiveError.notZip));
    });

    test('AC-5 - a ZIP that is not a proxyforge deck', () {
      expect(
        () => decode(zipOf({'photo.png': card()})),
        fails(DeckArchiveError.notProxyforge),
      );
      expect(
        () => decode(
          zipOf({...validEntries(), 'manifest.json': utf8.encode('[1]')}),
        ),
        fails(DeckArchiveError.notProxyforge),
      );
      expect(
        () => decode(
          zipOf({...validEntries(), 'manifest.json': utf8.encode('{nope')}),
        ),
        fails(DeckArchiveError.notProxyforge),
      );
      expect(
        () => decode(
          zipOf({
            ...validEntries(),
            'manifest.json': manifestOf(format: 'other'),
          }),
        ),
        fails(DeckArchiveError.notProxyforge),
      );
      for (final version in [null, '1', 0, 1.5]) {
        expect(
          () => decode(
            zipOf({
              ...validEntries(),
              'manifest.json': manifestOf(
                version: version,
                designs: [designJson('Or')],
              ),
            }),
          ),
          fails(DeckArchiveError.notProxyforge),
          reason: 'version $version',
        );
      }
      final noDecklist = validEntries()..remove('decklist.txt');
      expect(
        () => decode(zipOf(noDecklist)),
        fails(DeckArchiveError.notProxyforge),
      );
      expect(
        () => decode(
          zipOf({
            ...validEntries(),
            'decklist.txt': [0xff, 0xfe, 0xfd],
          }),
        ),
        fails(DeckArchiveError.notProxyforge),
      );
    });

    test('AC-5 - a newer format version is refused with its number', () {
      expect(
        () => decode(
          zipOf({
            ...validEntries(),
            'manifest.json': manifestOf(
              version: 2,
              designs: [designJson('Or')],
            ),
          }),
        ),
        throwsA(
          isA<DeckArchiveException>()
              .having((e) => e.error, 'error', DeckArchiveError.tooRecent)
              .having((e) => e.version, 'version', 2),
        ),
      );
    });

    test('AC-5 - unknown fields and unreferenced entries are ignored', () {
      final read = decode(
        zipOf({
          ...validEntries(),
          'manifest.json': manifestOf(
            designs: [
              {...designJson('Or'), 'futureField': 3},
            ],
            extra: {
              'printSettings': {'paper': 'A4'},
            },
          ),
          '__MACOSX/._decklist.txt': [0, 1, 2],
          '.DS_Store': [3, 4],
          'readme.txt': utf8.encode('bonjour'),
        }),
      );
      expect(read.designs.single.name, 'Or');
    });

    test('AC-5 - a game unknown or unavailable in this app', () {
      for (final game in ['onepiece', 'onePiece', 'chess', 3, null]) {
        expect(
          () => decode(
            zipOf({
              ...validEntries(),
              'manifest.json': manifestOf(
                game: game,
                designs: [designJson('Or')],
              ),
            }),
          ),
          fails(DeckArchiveError.unknownGame),
          reason: 'game $game',
        );
      }
    });

    test('AC-5 - unsafe entry names, even outside the manifest', () {
      for (final name in [
        '../../evil.png',
        'designs/../../evil.png',
        '/etc/evil.png',
        'C:/evil.png',
        'designs/ev\u0000il.png',
        'designs/ev\nil.png',
      ]) {
        expect(
          () => decode(zipOf({...validEntries(), name: card()})),
          fails(DeckArchiveError.unsafePath),
          reason: name,
        );
      }
    });

    test('AC-5 - a backslash path, written raw in the ZIP', () {
      // L'encodeur d'archive change `\` en `/` : on patche les octets.
      final zip = zipOf({...validEntries(), 'designs_.._.._evil.png': card()});
      final patched = Uint8List.fromList(zip);
      final text = latin1.decode(patched);
      for (final m in RegExp(
        r'designs_\.\._\.\._evil',
      ).allMatches(text).toList()) {
        patched.setRange(m.start, m.end, latin1.encode(r'designs\..\..\evil'));
      }
      expect(() => decode(patched), fails(DeckArchiveError.unsafePath));
    });

    test('AC-5 - a manifest path that leaves the archive is refused', () {
      expect(
        () => decode(
          zipOf({
            ...validEntries(),
            'manifest.json': manifestOf(
              designs: [designJson('Or', front: '../1-front.png')],
            ),
          }),
        ),
        fails(DeckArchiveError.unsafePath),
      );
    });

    test('AC-5 - duplicate entries are refused', () {
      final zip = zipOf({
        ...validEntries(),
        'decklist.tx2': utf8.encode('1 Autre deck\n'),
      });
      // Deux entrées « decklist.txt » : laquelle croire ? Aucune.
      final patched = Uint8List.fromList(zip);
      final text = latin1.decode(patched);
      for (final m in RegExp(r'decklist\.tx2').allMatches(text).toList()) {
        patched.setRange(m.start, m.end, latin1.encode('decklist.txt'));
      }
      expect(() => decode(patched), fails(DeckArchiveError.unsafePath));
    });

    test('AC-5 - too many entries', () {
      final entries = validEntries();
      for (var i = 0; i < 3; i++) {
        entries['extra$i.txt'] = [i];
      }
      expect(
        () => decode(
          zipOf(entries),
          limits: const DeckArchiveLimits(maxEntries: 5),
        ),
        fails(DeckArchiveError.tooManyFiles),
      );
      expect(
        decode(
          zipOf(entries),
          limits: const DeckArchiveLimits(maxEntries: 6),
        ).designs,
        hasLength(1),
      );
    });

    test('AC-5 - an archive over the size limit', () {
      final zip = zipOf(validEntries());
      expect(
        () => decode(
          zip,
          limits: DeckArchiveLimits(maxArchiveBytes: zip.length - 1),
        ),
        fails(DeckArchiveError.tooLarge),
      );
    });

    test('AC-5 - an image over its limit, even if the header lies', () {
      final png = card();
      final limits = DeckArchiveLimits(maxImageBytes: png.length - 1);
      final zip = zipOf(validEntries());
      expect(
        () => decode(zip, limits: limits),
        fails(DeckArchiveError.tooLarge),
      );
      // En-têtes qui annoncent 10 octets : la taille réelle est contrôlée
      // pendant la décompression.
      expect(
        () => decode(lieAboutSizes(zip, 10), limits: limits),
        fails(DeckArchiveError.tooLarge),
      );
    });

    test('AC-5 - a decompression bomb stops at the limit', () {
      final bomb = Uint8List(50 * 1024 * 1024); // 50 Mo de zéros
      final zip = zipOf({...validEntries(), 'designs/1-front.png': bomb});
      expect(zip.length, lessThan(1024 * 1024));
      expect(
        () => decode(
          lieAboutSizes(zip, 100),
          limits: const DeckArchiveLimits(maxImageBytes: 1024 * 1024),
        ),
        fails(DeckArchiveError.tooLarge),
      );
    });

    test('AC-5 - text over its limit, total over its limit', () {
      final zip = zipOf(
        validEntries(decklist: '1 Sol Ring [perso: Or]\n${'x' * 2000}'),
      );
      expect(
        () => decode(zip, limits: const DeckArchiveLimits(maxTextBytes: 1000)),
        fails(DeckArchiveError.tooLarge),
      );
      expect(
        () => decode(
          zipOf(validEntries()),
          limits: DeckArchiveLimits(maxTotalBytes: card().length),
        ),
        fails(DeckArchiveError.tooLarge),
      );
    });

    test('AC-5 - a malformed design list', () {
      for (final designs in <Object?>[
        'Or',
        [1],
        [
          {...designJson('Or'), 'name': ''},
        ],
        [
          {...designJson('Or'), 'name': 'O]r'},
        ],
        [
          {...designJson('Or'), 'name': '[Or'},
        ],
        [
          {...designJson('Or'), 'name': 'O' * 81},
        ],
        [
          {...designJson('Or')}..remove('identity'),
        ],
        [
          {...designJson('Or')}..remove('cardName'),
        ],
        [
          {...designJson('Or')}..remove('front'),
        ],
        [
          {...designJson('Or'), 'back': 3},
        ],
        [designJson('Or'), designJson(' or ', front: 'designs/2-front.png')],
      ]) {
        expect(
          () => decode(
            zipOf({
              ...validEntries(),
              'designs/2-front.png': card(),
              'manifest.json': manifestOf(designs: designs),
            }),
          ),
          fails(DeckArchiveError.invalidManifest),
          reason: '$designs',
        );
      }
    });

    test('AC-5 - the decklist cites a design missing from the manifest', () {
      expect(
        () => decode(
          zipOf(
            validEntries(
              decklist: '1 Sol Ring [perso: Or]\n1 Bolt [perso: Foudre]\n',
            ),
          ),
        ),
        throwsA(
          isA<DeckArchiveException>()
              .having((e) => e.error, 'error', DeckArchiveError.missingDesign)
              .having((e) => e.names, 'names', ['Foudre']),
        ),
      );
    });

    test('AC-5 - designs the decklist does not cite are dropped', () {
      final read = decode(
        zipOf({
          ...validEntries(),
          'designs/2-front.png': card(),
          'manifest.json': manifestOf(
            designs: [
              designJson('Or'),
              designJson('Inutile', front: 'designs/2-front.png'),
            ],
          ),
        }),
      );
      expect([for (final d in read.designs) d.name], ['Or']);
    });

    test('AC-5 - a design name matches its tag without case', () {
      final read = decode(
        zipOf(validEntries(decklist: '1 Sol Ring [perso:  OR ]\n')),
      );
      expect(read.designs.single.name, 'Or');
    });

    test('AC-5 - an image file missing from the ZIP', () {
      final entries = validEntries()..remove('designs/1-front.png');
      expect(
        () => decode(zipOf(entries)),
        throwsA(
          isA<DeckArchiveException>()
              .having((e) => e.error, 'error', DeckArchiveError.missingImage)
              .having((e) => e.names, 'names', ['Or'])
              .having((e) => e.back, 'back', isFalse),
        ),
      );
      expect(
        () => decode(
          zipOf({
            ...validEntries(),
            'manifest.json': manifestOf(
              designs: [designJson('Or', back: 'designs/1-back.png')],
            ),
          }),
        ),
        throwsA(
          isA<DeckArchiveException>()
              .having((e) => e.error, 'error', DeckArchiveError.missingImage)
              .having((e) => e.back, 'back (verso)', isTrue),
        ),
      );
    });

    test('AC-12 - an unreadable back image names the back face', () {
      expect(
        () => decode(
          zipOf({
            ...validEntries(),
            'designs/1-back.png': utf8.encode('not an image'),
            'manifest.json': manifestOf(
              designs: [designJson('Or', back: 'designs/1-back.png')],
            ),
          }),
        ),
        throwsA(
          isA<DeckArchiveException>()
              .having((e) => e.error, 'error', DeckArchiveError.badImage)
              .having((e) => e.names, 'names', ['Or'])
              .having((e) => e.back, 'back (verso)', isTrue),
        ),
      );
    });

    test('AC-5 - an image that is not a readable card picture', () {
      final gif = img.encodeGif(img.Image(width: 126, height: 176));
      final truncated = card().sublist(0, 60);
      final square = card(w: 176, h: 176);
      for (final (label, bytes) in [
        ('gif', gif),
        ('truncated', truncated),
        ('text', utf8.encode('not an image')),
        ('square', square),
      ]) {
        expect(
          () =>
              decode(zipOf({...validEntries(), 'designs/1-front.png': bytes})),
          throwsA(
            isA<DeckArchiveException>()
                .having((e) => e.error, 'error', DeckArchiveError.badImage)
                .having((e) => e.names, 'names', ['Or']),
          ),
          reason: label,
        );
      }
      expect(
        () => decode(
          zipOf(validEntries()),
          limits: const DeckArchiveLimits(maxSide: 150),
        ),
        fails(DeckArchiveError.badImage),
      );
    });

    test('AC-5 - a JPEG is accepted and returned as PNG pixels', () {
      final jpeg = card(jpeg: true);
      final read = decode(
        zipOf({...validEntries(), 'designs/1-front.png': jpeg}),
      );
      final front = read.designs.single.front;
      expect(isPng(front), isTrue);
      expect(samePixels(front, jpeg), isTrue);
    });

    test('AC-5 - accepted images are re-encoded (metadata dropped)', () {
      final image = img.Image(width: 126, height: 176)
        ..textData = {'Comment': 'secret client'};
      final png = img.encodePng(image);
      expect(latin1.decode(png).contains('secret client'), isTrue);
      final read = decode(
        zipOf({...validEntries(), 'designs/1-front.png': png}),
      );
      expect(
        latin1.decode(read.designs.single.front).contains('secret client'),
        isFalse,
      );
    });
  });
}
