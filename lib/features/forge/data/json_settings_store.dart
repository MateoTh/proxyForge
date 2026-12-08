import 'dart:convert';
import 'dart:io';

import '../domain/models/forge_settings.dart';
import '../domain/ports/settings_store.dart';
import '../domain/settings_codec.dart';

/// Lecture partagée des réglages JSON (EN-004 ; EN-005 : disque et web) :
/// absent ou illisible → `null` ; un dos personnalisé dont l'image a disparu
/// ([exists] faux) est retiré.
Future<ForgeSettings?> readSettingsJson(
  Future<String> Function() read, {
  required ForgeSettings initial,
  required Future<bool> Function(String path) exists,
}) async {
  final ForgeSettings? settings;
  try {
    settings = SettingsCodec.decode(jsonDecode(await read()), initial: initial);
  } on Object {
    return null;
  }
  if (settings == null) return null;
  final back = settings.print.backImagePath;
  if (back != null &&
      settings.print.backPreset == null &&
      !await exists(back)) {
    return settings.copyWith(
      print: settings.print.copyWith(backImagePath: null),
    );
  }
  return settings;
}

/// JSON des réglages tel qu'écrit sur disque et sur le web.
String encodeSettingsJson(ForgeSettings settings) =>
    const JsonEncoder.withIndent('  ').convert(SettingsCodec.encode(settings));

/// Réglages dans un fichier JSON (EN-004), comme FT-070 : `.part` puis
/// renommage ; absent ou illisible → `null`. Un dos personnalisé dont
/// l'image a disparu est retiré à la lecture.
class JsonSettingsStore implements SettingsStore {
  const JsonSettingsStore(this.file);

  final File file;

  @override
  Future<ForgeSettings?> load({required ForgeSettings initial}) =>
      readSettingsJson(
        file.readAsString,
        initial: initial,
        exists: (path) => File(path).exists(),
      );

  @override
  Future<void> save(ForgeSettings settings) async {
    await file.parent.create(recursive: true);
    final part = File('${file.path}.part');
    await part.writeAsString(encodeSettingsJson(settings), flush: true);
    await part.rename(file.path);
  }
}

/// Mobile (EN-001) : certains réglages sont imposés après lecture (pas
/// d'upscale, PDF seul), quoi qu'en dise le fichier.
class EnforcedSettingsStore implements SettingsStore {
  const EnforcedSettingsStore(this._inner, {required this.enforce});

  final SettingsStore _inner;
  final ForgeSettings Function(ForgeSettings) enforce;

  @override
  Future<ForgeSettings?> load({required ForgeSettings initial}) async {
    final s = await _inner.load(initial: initial);
    return s == null ? null : enforce(s);
  }

  @override
  Future<void> save(ForgeSettings settings) => _inner.save(settings);
}
