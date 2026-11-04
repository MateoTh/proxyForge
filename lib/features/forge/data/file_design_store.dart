import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

import '../domain/models/design.dart';
import '../domain/ports/design_store.dart';

/// Mes designs dans un dossier hors cache (FT-077) : `index.json` (écrit en
/// `.part` puis renommé, comme FT-070) et les images cadrées
/// `<id>-front.png` / `<id>-back.png`. Index absent ou illisible : vide ; une
/// entrée dont l'image manque est ignorée.
class FileDesignStore implements DesignStore {
  FileDesignStore(
    this.directory, {
    String Function()? newId,
    DateTime Function()? clock,
  }) : _newId = newId ?? _randomId,
       _clock = clock ?? DateTime.now;

  final Directory directory;
  final String Function() _newId;
  final DateTime Function() _clock;

  List<Design>? _designs;

  File get _index => File(p.join(directory.path, 'index.json'));

  static String _randomId() {
    final r = Random.secure();
    return List.generate(12, (_) => r.nextInt(16).toRadixString(16)).join();
  }

  @override
  Future<List<Design>> load() async => List.of(await _all());

  Future<List<Design>> _all() async => _designs ??= await _read();

  Future<List<Design>> _read() async {
    try {
      final json = jsonDecode(await _index.readAsString());
      if (json is! Map || json['designs'] is! List) return [];
      final out = <Design>[];
      for (final d in json['designs'] as List) {
        final design = _decode(d);
        if (design != null && File(design.frontPath).existsSync()) {
          out.add(design);
        }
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
    final oracle = d['oracleId'];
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
      oracleId: oracle,
      cardName: card,
      createdAt: created,
      frontPath: p.join(directory.path, front),
      backPath: back is String ? p.join(directory.path, back) : null,
      size: ImageSize(w, h),
    );
  }

  Map<String, Object?> _encode(Design d) => {
    'id': d.id,
    'name': d.name,
    'oracleId': d.oracleId,
    'cardName': d.cardName,
    'createdAt': d.createdAt.toUtc().toIso8601String(),
    'front': p.basename(d.frontPath),
    if (d.backPath case final back?) 'back': p.basename(back),
    'width': d.size.width,
    'height': d.size.height,
  };

  Future<void> _save(List<Design> designs) async {
    await directory.create(recursive: true);
    final part = File('${_index.path}.part');
    await part.writeAsString(
      const JsonEncoder.withIndent('  ')
          .convert({'designs': designs.map(_encode).toList()}),
      flush: true,
    );
    await part.rename(_index.path);
    _designs = designs;
  }

  @override
  Future<ImageSize?> measure(String path) async {
    try {
      final bytes = await File(path).readAsBytes();
      for (final decoder in [img.PngDecoder(), img.JpegDecoder()]) {
        if (!decoder.isValidFile(bytes)) continue;
        final info = decoder.startDecode(bytes);
        if (info == null || info.width == 0) return null;
        return ImageSize(info.width, info.height);
      }
      return null;
    } on Object {
      return null;
    }
  }

  /// Cadre [source] en PNG dans `<id>-<side>.png` (isolate : une photo de
  /// plusieurs mégapixels ne gèle pas l'interface).
  Future<String> _write(DesignSource source, String id, String side) async {
    await directory.create(recursive: true);
    final target = p.join(directory.path, '$id-$side.png');
    final rect = source.rect;
    final from = source.path;
    await Isolate.run(() async {
      final image = await img.decodeImageFile(from);
      if (image == null) throw FormatException('Image illisible', from);
      final cropped = img.copyCrop(
        image,
        x: rect.left,
        y: rect.top,
        width: rect.width,
        height: rect.height,
      );
      final part = File('$target.part');
      await part.writeAsBytes(img.encodePng(cropped, level: 1), flush: true);
      await part.rename(target);
    });
    return target;
  }

  Future<void> _deleteFiles(Design d) async {
    for (final path in [d.frontPath, ?d.backPath]) {
      final f = File(path);
      if (await f.exists()) await f.delete();
    }
  }

  @override
  Future<Design> add({
    required String name,
    required String oracleId,
    required String cardName,
    required DesignSource front,
    DesignSource? back,
  }) async {
    final all = await _all();
    final id = _newId();
    final design = Design(
      id: id,
      name: name,
      oracleId: oracleId,
      cardName: cardName,
      createdAt: _clock(),
      frontPath: await _write(front, id, 'front'),
      backPath: back == null ? null : await _write(back, id, 'back'),
      size: ImageSize(front.rect.width, front.rect.height),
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
