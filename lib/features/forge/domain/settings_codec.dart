import 'color_correction.dart';
import 'game/game_id.dart';
import 'models/card_language.dart';
import 'models/custom_layout.dart';
import 'models/display_language.dart';
import 'models/forge_settings.dart';
import 'models/print_plan.dart';
import 'models/print_settings.dart';

/// JSON ↔ `ForgeSettings` (EN-004), pur. FT-132 : cinq clés nouvelles sous
/// `print`, version inchangée ; relecture des fichiers d'avant (voir
/// `decode`). Les enums s'écrivent par leur nom ;
/// à la lecture, un champ absent ou inconnu reprend la valeur initiale, les
/// nombres sont bornés comme par les setters. Les clés `output` et
/// `backSuffix` des fichiers d'avant FT-095 sont ignorées.
abstract final class SettingsCodec {
  static const int version = 1;

  static Map<String, Object?> encode(ForgeSettings s) => {
    'version': version,
    'outputDir': s.outputDir,
    'scale': s.scale.name,
    'model': s.model,
    'skipUpscale': s.skipUpscale,
    'illustrationUpscale': s.illustrationUpscale,
    'preferredLanguage': s.preferredLanguage.code,
    'game': s.game.name,
    'gameIntroSeen': s.gameIntroSeen,
    'displayLanguage': s.displayLanguage?.code,
    'print': {
      'paper': s.print.paper.name,
      'bleed': s.print.bleed.name,
      'duplex': s.print.duplex.name,
      'cutMarks': s.print.cutMarks.name,
      'cutLayout': s.print.cutLayout.name,
      'cardMarks': s.print.cardMarks.name,
      'backImagePath': s.print.backImagePath,
      'backPreset': s.print.backPreset?.name,
      'colorPreset': s.print.colorPreset.name,
      'customMidtones': s.print.customMidtones,
      'customVibrance': s.print.customVibrance,
      'cardMarkPlacement': s.print.cardMarkPlacement.name,
      'cardMarkLength': s.print.cardMarkLength,
      'cardMarkWidth': s.print.cardMarkWidth,
      'cardMarkColor': s.print.cardMarkColor.name,
      'twoSided': s.print.twoSided.name,
      'layoutId': s.print.layoutId,
    },
    // FT-137 (Q8) : les dispositions perso, à la racine.
    'layouts': [for (final l in s.print.layouts) _encodeLayout(l)],
  };

  static Map<String, Object?> _encodeLayout(CustomLayout l) => {
    'id': l.id,
    'name': l.name,
    'kind': l.kind.name,
    'paper': l.paper.name,
    'orientation': l.orientation.name,
    'columns': l.columns,
    'rows': l.rows,
    'gapX': l.gapX,
    'gapY': l.gapY,
    'offsetX': l.offsetX,
    'offsetY': l.offsetY,
    'blanks': [
      for (final (c, r) in l.blanks) [c, r],
    ],
  };

  /// FT-137 : une perso illisible (champ manquant ou d'un mauvais type) est
  /// ignorée ; les valeurs sont bornées et arrondies comme à la saisie.
  static CustomLayout? _decodeLayout(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final name = json['name'];
    final kind = CutLayout.values.asNameMap()[json['kind']];
    final paper = PaperSize.values.asNameMap()[json['paper']];
    final orientation = PageOrientation.values.asNameMap()[json['orientation']];
    final columns = json['columns'];
    final rows = json['rows'];
    final gapX = json['gapX'];
    final gapY = json['gapY'];
    if (id is! String ||
        id.isEmpty ||
        name is! String ||
        kind == null ||
        paper == null ||
        orientation == null ||
        columns is! int ||
        rows is! int ||
        gapX is! num ||
        gapY is! num) {
      return null;
    }
    final offsetX = json['offsetX'];
    final offsetY = json['offsetY'];
    final blanks = <SlotPos>{};
    if (json['blanks'] case final List<Object?> list) {
      for (final b in list) {
        if (b case [final int c, final int r]) blanks.add((c, r));
      }
    }
    var layout = CustomLayout(
      id: id,
      name: name,
      kind: kind,
      paper: paper,
      orientation: orientation,
      columns: 1,
      rows: 1,
      gapX: 0,
      gapY: 0,
    );
    layout = layout
        .withColumns(columns)
        .withRows(rows)
        .withGapX(gapX.toDouble())
        .withGapY(gapY.toDouble())
        .withOffsetX(offsetX is num ? offsetX.toDouble() : 0)
        .withOffsetY(offsetY is num ? offsetY.toDouble() : 0);
    for (final pos in blanks) {
      layout = layout.toggleBlank(pos);
    }
    return layout;
  }

  /// `null` si [json] n'est pas un objet de la version connue.
  static ForgeSettings? decode(Object? json, {required ForgeSettings initial}) {
    if (json is! Map || json['version'] != version) return null;
    T pick<T extends Enum>(List<T> values, Object? name, T fallback) =>
        values.asNameMap()[name] ?? fallback;
    String str(Map m, String key, String fallback) =>
        m[key] is String ? m[key] as String : fallback;
    final i = initial.print;
    final p = json['print'] is Map ? json['print'] as Map : const {};
    final step = ForgeSettings.illustrationStep;
    final illustration = json['illustrationUpscale'] is int
        ? ((json['illustrationUpscale'] as int) / step).round() * step
        : initial.illustrationUpscale;
    final color = ColorCorrection.clamped(
      midtones: p['customMidtones'] is int
          ? p['customMidtones'] as int
          : i.customMidtones,
      vibrance: p['customVibrance'] is int
          ? p['customVibrance'] as int
          : i.customVibrance,
    );
    // FT-132 : un fichier sans `cardMarkLength` date d'avant FT-132. Les
    // traits aux cartes y étaient ignorés sans traits de coupe (FT-059) et
    // les amorces des arrondis mesuraient 1,5 mm : on relit de quoi garder
    // le même PDF.
    final legacy = !p.containsKey('cardMarkLength');
    // FT-137 : dispositions perso ; la première d'un identifiant gagne.
    final layouts = <CustomLayout>[];
    if (json['layouts'] case final List<Object?> list) {
      for (final item in list) {
        final l = _decodeLayout(item);
        if (l != null && !layouts.any((e) => e.id == l.id)) layouts.add(l);
      }
    }
    final paper = pick(PaperSize.values, p['paper'], i.paper);
    // Q13 : une perso choisie introuvable ou faite pour un autre papier est
    // oubliée ; `cutLayout` garde son type.
    final layoutId =
        p['layoutId'] is String &&
            layouts.any((l) => l.id == p['layoutId'] && l.paper == paper)
        ? p['layoutId'] as String
        : null;
    final cutMarks = pick(CutMarks.values, p['cutMarks'], i.cutMarks);
    var cardMarks = pick(CardMarks.values, p['cardMarks'], i.cardMarks);
    if (legacy && cutMarks == CutMarks.none) cardMarks = CardMarks.none;
    double mm(Object? v, double fallback, double Function(double) clamp) =>
        v is num ? clamp(v.toDouble()) : fallback;
    final length = legacy
        ? (cardMarks == CardMarks.rounded ? 1.5 : i.cardMarkLength)
        : mm(
            p['cardMarkLength'],
            i.cardMarkLength,
            PrintSettings.clampCardMarkLength,
          );
    return ForgeSettings(
      outputDir: str(json, 'outputDir', initial.outputDir),
      scale: pick(Scale.values, json['scale'], initial.scale),
      model: json.containsKey('model')
          ? (json['model'] is String ? json['model'] as String : null)
          : initial.model,
      skipUpscale: json['skipUpscale'] is bool
          ? json['skipUpscale'] as bool
          : initial.skipUpscale,
      illustrationUpscale: illustration.clamp(0, 100),
      preferredLanguage: json.containsKey('preferredLanguage')
          ? CardLanguage.fromCode(
                  json['preferredLanguage'] is String
                      ? json['preferredLanguage'] as String
                      : null,
                ) ??
                CardLanguage.en
          : initial.preferredLanguage,
      // FT-114 : absent (réglages d'avant) ou inconnu → Magic.
      game: json.containsKey('game')
          ? GameId.values.asNameMap()[json['game']] ?? GameId.magic
          : initial.game,
      gameIntroSeen: json['gameIntroSeen'] is bool
          ? json['gameIntroSeen'] as bool
          : initial.gameIntroSeen,
      // FT-130 : absent (réglages d'avant) → la valeur initiale ; inconnu →
      // `null`, on suit le système.
      displayLanguage: json.containsKey('displayLanguage')
          ? DisplayLanguage.fromCode(json['displayLanguage'])
          : initial.displayLanguage,
      print: PrintSettings(
        paper: paper,
        bleed: pick(Bleed.values, p['bleed'], i.bleed),
        duplex: pick(Duplex.values, p['duplex'], i.duplex),
        cutMarks: cutMarks,
        cutLayout: pick(CutLayout.values, p['cutLayout'], i.cutLayout),
        cardMarks: cardMarks,
        backImagePath: p.containsKey('backImagePath')
            ? (p['backImagePath'] is String
                  ? p['backImagePath'] as String
                  : null)
            : i.backImagePath,
        backPreset: p.containsKey('backPreset')
            ? BackPreset.values.asNameMap()[p['backPreset']]
            : i.backPreset,
        colorPreset: pick(ColorPreset.values, p['colorPreset'], i.colorPreset),
        customMidtones: color.midtones,
        customVibrance: color.vibrance,
        cardMarkPlacement: pick(
          CardMarkPlacement.values,
          p['cardMarkPlacement'],
          i.cardMarkPlacement,
        ),
        cardMarkLength: length,
        cardMarkWidth: mm(
          p['cardMarkWidth'],
          i.cardMarkWidth,
          PrintSettings.clampCardMarkWidth,
        ),
        cardMarkColor: pick(
          CardMarkColor.values,
          p['cardMarkColor'],
          i.cardMarkColor,
        ),
        twoSided: pick(TwoSidedPrint.values, p['twoSided'], i.twoSided),
        layouts: layouts,
        layoutId: layoutId,
      ),
    );
  }
}
