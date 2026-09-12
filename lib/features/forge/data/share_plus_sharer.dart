import 'package:share_plus/share_plus.dart';

import '../domain/ports/sharer.dart';

/// Signature de `SharePlus.instance.share`, injectable pour les tests.
typedef ShareDelegate = Future<ShareResult> Function(ShareParams params);

/// Feuille de partage native via `share_plus` (EN-001). Le résultat du
/// partage (annulé, réussi, indisponible) n'intéresse pas le pipeline.
class SharePlusSharer implements Sharer {
  const SharePlusSharer({this._share});

  final ShareDelegate? _share;

  Future<ShareResult> _run(ShareParams params) =>
      (_share ?? SharePlus.instance.share)(params);

  @override
  Future<void> shareFiles(List<String> paths) async {
    await _run(ShareParams(files: [for (final p in paths) XFile(p)]));
  }

  @override
  Future<void> shareText(String text) async {
    await _run(ShareParams(text: text));
  }
}
