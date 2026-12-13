import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:image/image.dart' as img;

import '../domain/deck_archive/deck_archive.dart';
import '../domain/design_library.dart';
import '../domain/game/game_id.dart';
import '../domain/models/design.dart';
import '../domain/ports/deck_transfer.dart';
import 'design_codec.dart';

/// Écrit [deck] en ZIP v1 (FT-121), sans `dart:io` (web compris) :
/// `manifest.json` en premier, `decklist.txt`, puis les PNG sous
/// `designs/<n>-front.png` / `designs/<n>-back.png` (n = rang, l'id interne
/// de Mes designs ne sort pas). Les PNG, déjà compressés, sont stockés tels
/// quels.
Uint8List encodeDeckArchive(DeckArchive deck) {
  final images = <ArchiveFile>[];
  final designs = <Map<String, Object?>>[];
  for (final (i, d) in deck.designs.indexed) {
    final front = '${DeckArchiveFormat.designsDir}/${i + 1}-front.png';
    final back = d.back == null
        ? null
        : '${DeckArchiveFormat.designsDir}/${i + 1}-back.png';
    designs.add({
      'name': d.name,
      'identity': d.identity,
      'cardName': d.cardName,
      'front': front,
      'back': back,
      'width': d.size.width,
      'height': d.size.height,
    });
    images.add(ArchiveFile.noCompress(front, d.front.length, d.front));
    if (d.back case final bytes? when back != null) {
      images.add(ArchiveFile.noCompress(back, bytes.length, bytes));
    }
  }
  final manifest = const JsonEncoder.withIndent('  ').convert({
    'format': DeckArchiveFormat.name,
    'version': DeckArchiveFormat.version,
    'app': deck.app,
    'game': deck.game.name,
    if (deck.createdAt case final at?)
      'createdAt': at.toUtc().toIso8601String(),
    'decklist': DeckArchiveFormat.decklist,
    'designs': designs,
  });
  final archive = Archive()
    ..addFile(
      ArchiveFile.bytes(DeckArchiveFormat.manifest, utf8.encode(manifest)),
    )
    ..addFile(
      ArchiveFile.bytes(DeckArchiveFormat.decklist, utf8.encode(deck.decklist)),
    );
  images.forEach(archive.addFile);
  return ZipEncoder().encodeBytes(archive);
}

/// Lit un ZIP reçu (FT-121) : donnée non fiable, tout est vérifié en mémoire
/// avant de rendre quoi que ce soit ; lève [DeckArchiveException] au premier
/// défaut. [games] : les jeux disponibles dans l'app. Les images rendues
/// sont réencodées en PNG (seuls les pixels passent). Fonction pure, lançable
/// dans un isolate.
///
/// Les noms d'entrées ne servent jamais de chemin d'écriture ; ils sont
/// quand même tous contrôlés. La décompression est faite ici, entrée par
/// entrée, et s'arrête dès que la taille **réelle** dépasse la limite (les
/// tailles déclarées dans les en-têtes peuvent mentir).
DeckArchive decodeDeckArchive(
  Uint8List bytes, {
  required Set<GameId> games,
  DeckArchiveLimits limits = const DeckArchiveLimits(),
}) => _Reader(bytes, games, limits).read();

Never _fail(
  DeckArchiveError error, {
  List<String> names = const [],
  int? version,
  String? detail,
  bool back = false,
}) => throw DeckArchiveException(
  error,
  names: names,
  version: version,
  detail: detail,
  back: back,
);

/// Un nom d'entrée ou un chemin du manifeste acceptable : relatif, sans
/// `..`, sans `\`, sans lecteur, sans caractère de contrôle.
bool _safePath(String name) =>
    name.isNotEmpty &&
    !name.startsWith('/') &&
    !name.contains(r'\') &&
    !RegExp('^[A-Za-z]:').hasMatch(name) &&
    !name.codeUnits.any((c) => c < 0x20 || c == 0x7f) &&
    !name.split('/').contains('..');

class _TooLarge implements Exception {}

/// Sortie de décompression bornée : lève dès que [cap] est dépassé.
class _CappedOutput extends OutputMemoryStream {
  _CappedOutput(this.cap);

  final int cap;

  void _grow(int more) {
    if (length + more > cap) throw _TooLarge();
  }

  @override
  void writeByte(int value) {
    _grow(1);
    super.writeByte(value);
  }

  @override
  void writeBytes(List<int> bytes, {int? length}) {
    _grow(length ?? bytes.length);
    super.writeBytes(bytes, length: length);
  }

  @override
  void writeStream(InputStream stream) {
    _grow(stream.length);
    super.writeStream(stream);
  }

  @override
  void writeBackReference(int distance, int count) {
    _grow(count);
    super.writeBackReference(distance, count);
  }
}

class _Reader {
  _Reader(this.bytes, this.games, this.limits);

  final Uint8List bytes;
  final Set<GameId> games;
  final DeckArchiveLimits limits;
  final Map<String, ZipFile> _entries = {};
  int _total = 0;

  DeckArchive read() {
    if (bytes.length > limits.maxArchiveBytes) _fail(DeckArchiveError.tooLarge);
    _list();
    final manifest = _manifest();
    final game = _game(manifest['game']);
    final decklistPath = switch (manifest['decklist']) {
      final String path => path,
      _ => DeckArchiveFormat.decklist,
    };
    if (!_safePath(decklistPath)) {
      _fail(DeckArchiveError.unsafePath, detail: decklistPath);
    }
    if (!_entries.containsKey(decklistPath)) {
      _fail(DeckArchiveError.notProxyforge, detail: 'no decklist');
    }
    final decklist = _text(decklistPath);
    final declared = _designs(manifest['designs']);
    final byKey = {
      for (final d in declared) DesignLibrary.normalize(d.name): d,
    };
    final cited = persoNames(decklist);
    final missing = [
      for (final name in cited)
        if (!byKey.containsKey(DesignLibrary.normalize(name))) name,
    ];
    if (missing.isNotEmpty) {
      _fail(DeckArchiveError.missingDesign, names: missing);
    }
    final wanted = {for (final name in cited) DesignLibrary.normalize(name)};
    return DeckArchive(
      game: game,
      decklist: decklist,
      designs: [
        for (final d in declared)
          if (wanted.contains(DesignLibrary.normalize(d.name))) _design(d),
      ],
      app: switch (manifest['app']) {
        final String app => app,
        _ => '',
      },
      createdAt: switch (manifest['createdAt']) {
        final String at => DateTime.tryParse(at),
        _ => null,
      },
    );
  }

  /// Répertoire central : nombre d'entrées, noms, doublons.
  void _list() {
    final List<ZipFileHeader> headers;
    try {
      headers = (ZipDirectory()..read(InputMemoryStream(bytes))).fileHeaders;
    } on Object {
      _fail(DeckArchiveError.notZip);
    }
    if (headers.isEmpty) _fail(DeckArchiveError.notZip);
    if (headers.length > limits.maxEntries) {
      _fail(DeckArchiveError.tooManyFiles);
    }
    for (final h in headers) {
      final file = h.file;
      if (file == null) _fail(DeckArchiveError.notZip);
      // Le nom du répertoire central et celui de l'en-tête local doivent
      // être sûrs et identiques.
      for (final name in {h.filename, file.filename}) {
        if (!_safePath(name)) _fail(DeckArchiveError.unsafePath, detail: name);
      }
      if (h.filename != file.filename) {
        _fail(DeckArchiveError.unsafePath, detail: h.filename);
      }
      if (_entries.containsKey(h.filename)) {
        _fail(DeckArchiveError.unsafePath, detail: 'duplicate ${h.filename}');
      }
      _entries[h.filename] = file;
    }
  }

  /// Contenu décompressé de [name], borné par [cap] et par le total.
  Uint8List _bytes(String name, int cap) {
    final file = _entries[name]!;
    if ((file.flags & 1) != 0) {
      _fail(DeckArchiveError.notZip, detail: 'encrypted');
    }
    final limit = min(cap, limits.maxTotalBytes - _total);
    if (file.uncompressedSize > limit) _fail(DeckArchiveError.tooLarge);
    final out = _CappedOutput(limit);
    try {
      final raw = InputMemoryStream(
        file.getStream(decompress: false).toUint8List(),
      );
      switch (file.compressionMethod) {
        case CompressionType.none:
          out.writeStream(raw);
        case CompressionType.deflate:
          Inflate.stream(raw, output: out);
        default:
          _fail(DeckArchiveError.notZip, detail: 'compression');
      }
    } on _TooLarge {
      _fail(DeckArchiveError.tooLarge, detail: name);
    } on DeckArchiveException {
      rethrow;
    } on Object {
      _fail(DeckArchiveError.notZip, detail: name);
    }
    final data = out.getBytes();
    if (getCrc32(data) != file.crc32) {
      _fail(DeckArchiveError.notZip, detail: 'crc');
    }
    _total += data.length;
    return data;
  }

  String _text(String name) {
    final data = _bytes(name, limits.maxTextBytes);
    try {
      return utf8.decode(data);
    } on FormatException {
      _fail(DeckArchiveError.notProxyforge, detail: 'utf8 $name');
    }
  }

  Map<String, Object?> _manifest() {
    if (!_entries.containsKey(DeckArchiveFormat.manifest)) {
      _fail(DeckArchiveError.notProxyforge, detail: 'no manifest');
    }
    final Object? json;
    try {
      json = jsonDecode(_text(DeckArchiveFormat.manifest));
    } on FormatException {
      _fail(DeckArchiveError.notProxyforge, detail: 'json');
    }
    if (json is! Map<String, Object?> ||
        json['format'] != DeckArchiveFormat.name) {
      _fail(DeckArchiveError.notProxyforge, detail: 'format');
    }
    final version = json['version'];
    if (version is! int || version < 1) {
      _fail(DeckArchiveError.notProxyforge, detail: 'version');
    }
    if (version > DeckArchiveFormat.version) {
      _fail(DeckArchiveError.tooRecent, version: version);
    }
    return json;
  }

  GameId _game(Object? name) {
    final game = name is String ? GameId.values.asNameMap()[name] : null;
    if (game == null || !games.contains(game)) {
      _fail(DeckArchiveError.unknownGame, detail: '$name');
    }
    return game;
  }

  List<_Declared> _designs(Object? json) {
    if (json is! List) _fail(DeckArchiveError.invalidManifest);
    final out = <_Declared>[];
    final keys = <String>{};
    for (final d in json) {
      if (d is! Map) _fail(DeckArchiveError.invalidManifest);
      final name = d['name'];
      final identity = d['identity'];
      final cardName = d['cardName'];
      final front = d['front'];
      final back = d['back'];
      if (name is! String ||
          identity is! String ||
          identity.isEmpty ||
          cardName is! String ||
          front is! String ||
          (back != null && back is! String)) {
        _fail(DeckArchiveError.invalidManifest);
      }
      if (name.trim().isEmpty ||
          name.contains('[') ||
          name.contains(']') ||
          name.length > 80 ||
          !keys.add(DesignLibrary.normalize(name))) {
        _fail(DeckArchiveError.invalidManifest, detail: name);
      }
      for (final path in [front, if (back is String) back]) {
        if (!_safePath(path)) _fail(DeckArchiveError.unsafePath, detail: path);
      }
      out.add(
        _Declared(
          name: name,
          identity: identity,
          cardName: cardName,
          front: front,
          back: back as String?,
        ),
      );
    }
    return out;
  }

  ArchivedDesign _design(_Declared d) {
    final (front, size) = _image(d.name, d.front);
    final back = d.back == null ? null : _image(d.name, d.back!, back: true).$1;
    return ArchivedDesign(
      name: d.name,
      identity: d.identity,
      cardName: d.cardName,
      front: front,
      back: back,
      size: size,
    );
  }

  /// Image vérifiée (PNG / JPEG, taille, format carte) et réencodée en PNG.
  (Uint8List, ImageSize) _image(
    String design,
    String path, {
    bool back = false,
  }) {
    if (!_entries.containsKey(path)) {
      _fail(DeckArchiveError.missingImage, names: [design], back: back);
    }
    final data = _bytes(path, limits.maxImageBytes);
    Never bad() => _fail(
      DeckArchiveError.badImage,
      names: [design],
      detail: path,
      back: back,
    );
    final size = measureImageBytes(data);
    if (size == null ||
        size.width > limits.maxSide ||
        size.height > limits.maxSide ||
        !_cardRatio(size)) {
      bad();
    }
    final img.Image? image;
    try {
      image = img.decodeImage(data);
    } on Object {
      bad();
    }
    if (image == null ||
        image.width != size.width ||
        image.height != size.height) {
      bad();
    }
    // Seuls les pixels passent : ni texte, ni profil, ni EXIF, ni animation.
    final clean = img.Image.from(image, noAnimation: true)
      ..textData = null
      ..iccProfile = null
      ..exif = img.ExifData();
    return (img.encodePng(clean, level: 1), size);
  }

  /// 63:88 à ±1 %.
  static bool _cardRatio(ImageSize s) =>
      (s.width * 88 - s.height * 63).abs() <= s.height * 63 * 0.01;
}

class _Declared {
  const _Declared({
    required this.name,
    required this.identity,
    required this.cardName,
    required this.front,
    required this.back,
  });

  final String name;
  final String identity;
  final String cardName;
  final String front;
  final String? back;
}

/// [DeckArchiveCodec] en Dart pur (web) : sur le fil courant.
class ArchiveDeckCodec implements DeckArchiveCodec {
  const ArchiveDeckCodec();

  @override
  Future<Uint8List> encode(DeckArchive deck) async => encodeDeckArchive(deck);

  @override
  Future<DeckArchive> decode(
    Uint8List bytes, {
    required Set<GameId> games,
  }) async => decodeDeckArchive(bytes, games: games);
}
