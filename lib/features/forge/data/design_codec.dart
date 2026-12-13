import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../domain/models/design.dart';
import '../domain/ports/design_store.dart';
import '../domain/game/game_id.dart';

/// Cœur de Mes designs (FT-077), sans `dart:io` (EN-005 AC-5) : index JSON,
/// mesure et recadrage depuis les octets, et le cycle ajout / remplacement /
/// renommage / suppression. Le disque ([FileDesignStore]) et les fichiers
/// virtuels (`WebDesignStore`) ne fournissent que les I/O.
///
/// Index absent ou illisible : bibliothèque vide ; une entrée dont l'image
/// manque est ignorée. Images cadrées : `<id>-front.png` / `<id>-back.png`.
abstract class DesignStoreCore implements DesignStore {
  DesignStoreCore({String Function()? newId, DateTime Function()? clock})
    : _newId = newId ?? _randomId,
      _clock = clock ?? DateTime.now;

  final String Function() _newId;
  final DateTime Function() _clock;
  List<Design>? _designs;

  /// Chemin absolu d'un fichier du dossier des designs.
  String pathOf(String name);

  /// Nom d'un fichier du dossier à partir de son chemin.
  String nameOf(String path);

  /// Texte de `index.json` ; lève s'il est absent.
  Future<String> readIndex();

  Future<void> writeIndex(String json);

  Future<bool> exists(String path);

  Future<Uint8List> readBytes(String path);

  /// Cadre [source] en PNG dans [target].
  Future<void> writeCropped(DesignSource source, String target);

  Future<void> deleteFile(String path);

  /// Écrit [bytes] dans [path] (FT-121).
  Future<void> writeFile(String path, Uint8List bytes);

  @override
  Future<Uint8List> readImage(String path) => readBytes(path);

  /// Écrit les PNG d'un design sous l'id [id] ; rend (recto, verso).
  Future<(String, String?)> _writePng(
    String id,
    Uint8List front,
    Uint8List? back,
  ) async {
    final frontPath = pathOf('$id-front.png');
    await writeFile(frontPath, front);
    if (back == null) return (frontPath, null);
    final backPath = pathOf('$id-back.png');
    await writeFile(backPath, back);
    return (frontPath, backPath);
  }

  @override
  Future<Design> addPng({
    required String name,
    required String identity,
    required String cardName,
    required GameId game,
    required Uint8List front,
    required ImageSize size,
    Uint8List? back,
  }) async {
    final all = await _all();
    final id = _newId();
    final (frontPath, backPath) = await _writePng(id, front, back);
    final design = Design(
      id: id,
      name: name,
      identity: identity,
      cardName: cardName,
      createdAt: _clock(),
      frontPath: frontPath,
      backPath: backPath,
      size: size,
      game: game,
    );
    await _save([...all, design]);
    return design;
  }

  @override
  Future<Design> replaceWithPng(
    Design design, {
    required String identity,
    required String cardName,
    required GameId game,
    required Uint8List front,
    required ImageSize size,
    Uint8List? back,
  }) async {
    final all = await _all();
    final id = _newId();
    final (frontPath, backPath) = await _writePng(id, front, back);
    final replaced = Design(
      id: id,
      name: design.name,
      identity: identity,
      cardName: cardName,
      createdAt: design.createdAt,
      frontPath: frontPath,
      backPath: backPath,
      size: size,
      game: game,
    );
    await _save([for (final d in all) d.id == design.id ? replaced : d]);
    await _deleteFiles(design);
    return replaced;
  }

  static String _randomId() {
    final r = Random.secure();
    return List.generate(12, (_) => r.nextInt(16).toRadixString(16)).join();
  }

  @override
  Future<List<Design>> load() async => List.of(await _all());

  Future<List<Design>> _all() async => _designs ??= await _read();

  Future<List<Design>> _read() async {
    try {
      final json = jsonDecode(await readIndex());
      if (json is! Map || json['designs'] is! List) return [];
      final out = <Design>[];
      for (final d in json['designs'] as List) {
        final design = _decode(d);
        if (design != null && await exists(design.frontPath)) out.add(design);
      }
      return out;
    } on Object {
      return [];
    }
  }

  Design? _decode(Object? d) {
    if (d is! Map) return null;
    final id = d['id'];
    final name = d['name'];
    // EN-006 : la clé JSON reste `oracleId` ; sans `game`, un design Magic.
    final oracle = d['oracleId'];
    final game = GameId.values.asNameMap()[d['game']] ?? GameId.magic;
    final card = d['cardName'];
    final created = DateTime.tryParse('${d['createdAt']}');
    final front = d['front'];
    final back = d['back'];
    final w = d['width'];
    final h = d['height'];
    if (id is! String ||
        name is! String ||
        oracle is! String ||
        card is! String ||
        created == null ||
        front is! String ||
        w is! int ||
        h is! int) {
      return null;
    }
    return Design(
      id: id,
      name: name,
      identity: oracle,
      cardName: card,
      createdAt: created,
      frontPath: pathOf(front),
      backPath: back is String ? pathOf(back) : null,
      size: ImageSize(w, h),
      game: game,
    );
  }

  Map<String, Object?> _encode(Design d) => {
    'id': d.id,
    'name': d.name,
    'oracleId': d.identity,
    'game': d.game.name,
    'cardName': d.cardName,
    'createdAt': d.createdAt.toUtc().toIso8601String(),
    'front': nameOf(d.frontPath),
    if (d.backPath case final back?) 'back': nameOf(back),
    'width': d.size.width,
    'height': d.size.height,
  };

  Future<void> _save(List<Design> designs) async {
    await writeIndex(
      const JsonEncoder.withIndent('  ')
          .convert({'designs': designs.map(_encode).toList()}),
    );
    _designs = designs;
  }

  @override
  Future<ImageSize?> measure(String path) async {
    try {
      return measureImageBytes(await readBytes(path));
    } on Object {
      return null;
    }
  }

  Future<String> _write(DesignSource source, String id, String side) async {
    final target = pathOf('$id-$side.png');
    await writeCropped(source, target);
    return target;
  }

  Future<void> _deleteFiles(Design d) async {
    for (final path in [d.frontPath, ?d.backPath]) {
      if (await exists(path)) await deleteFile(path);
    }
  }

  @override
  Future<Design> add({
    required String name,
    required String identity,
    required String cardName,
    required DesignSource front,
    DesignSource? back,
    GameId game = GameId.magic,
  }) async {
    final all = await _all();
    final id = _newId();
    final design = Design(
      id: id,
      name: name,
      identity: identity,
      cardName: cardName,
      createdAt: _clock(),
      frontPath: await _write(front, id, 'front'),
      backPath: back == null ? null : await _write(back, id, 'back'),
      size: ImageSize(front.rect.width, front.rect.height),
      game: game,
    );
    await _save([...all, design]);
    return design;
  }

  @override
  Future<Design> replaceImage(
    Design design, {
    required DesignSource front,
    DesignSource? back,
  }) async {
    final all = await _all();
    final id = _newId();
    final replaced = design.withImages(
      id: id,
      frontPath: await _write(front, id, 'front'),
      backPath: back == null ? null : await _write(back, id, 'back'),
      size: ImageSize(front.rect.width, front.rect.height),
    );
    await _save([for (final d in all) d.id == design.id ? replaced : d]);
    await _deleteFiles(design);
    return replaced;
  }

  @override
  Future<Design> rename(Design design, String name) async {
    final all = await _all();
    final renamed = design.renamed(name);
    await _save([for (final d in all) d.id == design.id ? renamed : d]);
    return renamed;
  }

  @override
  Future<void> remove(Design design) async {
    final all = await _all();
    await _save([
      for (final d in all)
        if (d.id != design.id) d,
    ]);
    await _deleteFiles(design);
  }
}

/// Taille d'un PNG ou d'un JPEG lue dans son en-tête ; `null` sinon.
ImageSize? measureImageBytes(Uint8List bytes) {
  for (final decoder in [img.PngDecoder(), img.JpegDecoder()]) {
    if (!decoder.isValidFile(bytes)) continue;
    final info = decoder.startDecode(bytes);
    if (info == null || info.width == 0) return null;
    return ImageSize(info.width, info.height);
  }
  return null;
}

/// Image [bytes] cadrée sur [rect], en PNG. Lève `FormatException` si
/// l'image est illisible.
Uint8List cropDesignPng(Uint8List bytes, CropRect rect, {String? source}) {
  final image = img.decodeImage(bytes);
  if (image == null) throw FormatException('Image illisible', source);
  final cropped = img.copyCrop(
    image,
    x: rect.left,
    y: rect.top,
    width: rect.width,
    height: rect.height,
  );
  return img.encodePng(cropped, level: 1);
}
