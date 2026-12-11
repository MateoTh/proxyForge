import 'dart:convert';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../../domain/ports/design_store.dart';
import '../design_codec.dart';
import 'virtual_files.dart';

/// Mes designs du web (EN-005 AC-5) : même cœur que le disque
/// ([DesignStoreCore]), sous `/support/designs/` (persisté). Le recadrage
/// tourne sur le fil principal — une grande photo fige l'interface le temps
/// du décodage (accepté pour le socle).
class WebDesignStore extends DesignStoreCore {
  WebDesignStore(this.files, {super.newId, super.clock});

  static const String directory = '/support/designs';

  final VirtualFiles files;

  @override
  String pathOf(String name) => p.posix.join(directory, name);

  @override
  String nameOf(String path) => p.posix.basename(path);

  @override
  Future<String> readIndex() async =>
      utf8.decode(files.read(pathOf('index.json')));

  @override
  Future<void> writeIndex(String json) =>
      files.write(pathOf('index.json'), utf8.encode(json));

  @override
  Future<bool> exists(String path) async => files.exists(path);

  @override
  Future<Uint8List> readBytes(String path) async => files.read(path);

  @override
  Future<void> writeCropped(DesignSource source, String target) async {
    await Future<void>.delayed(Duration.zero);
    final png = cropDesignPng(
      files.read(source.path),
      source.rect,
      source: source.path,
    );
    await files.write(target, png);
  }

  @override
  Future<void> deleteFile(String path) => files.delete(path);

  @override
  Future<void> writeFile(String path, Uint8List bytes) =>
      throw UnimplementedError();
}
