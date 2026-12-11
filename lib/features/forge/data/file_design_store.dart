import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../domain/ports/design_store.dart';
import 'design_codec.dart';

/// Mes designs dans un dossier hors cache (FT-077) : `index.json` (écrit en
/// `.part` puis renommé, comme FT-070) et les images cadrées
/// `<id>-front.png` / `<id>-back.png`. Le cycle de vie et l'index sont dans
/// [DesignStoreCore] (EN-005 : partagés avec le web).
class FileDesignStore extends DesignStoreCore {
  FileDesignStore(this.directory, {super.newId, super.clock});

  final Directory directory;

  File get _index => File(p.join(directory.path, 'index.json'));

  @override
  String pathOf(String name) => p.join(directory.path, name);

  @override
  String nameOf(String path) => p.basename(path);

  @override
  Future<String> readIndex() => _index.readAsString();

  @override
  Future<void> writeIndex(String json) async {
    await directory.create(recursive: true);
    final part = File('${_index.path}.part');
    await part.writeAsString(json, flush: true);
    await part.rename(_index.path);
  }

  @override
  Future<bool> exists(String path) => File(path).exists();

  @override
  Future<Uint8List> readBytes(String path) => File(path).readAsBytes();

  /// En isolate : une photo de plusieurs mégapixels ne gèle pas l'interface.
  @override
  Future<void> writeCropped(DesignSource source, String target) async {
    await directory.create(recursive: true);
    final rect = source.rect;
    final from = source.path;
    await Isolate.run(() async {
      final png = cropDesignPng(
        await File(from).readAsBytes(),
        rect,
        source: from,
      );
      final part = File('$target.part');
      await part.writeAsBytes(png, flush: true);
      await part.rename(target);
    });
  }

  @override
  Future<void> deleteFile(String path) => File(path).delete();

  /// Écrit en `.part` puis renomme, comme l'index.
  @override
  Future<void> writeFile(String path, Uint8List bytes) async {
    await directory.create(recursive: true);
    final part = File('$path.part');
    await part.writeAsBytes(bytes, flush: true);
    await part.rename(path);
  }
}
