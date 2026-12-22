import 'color_correction.dart';
import 'game/game_id.dart';
import 'models/card_language.dart';
import 'models/display_language.dart';
import 'models/forge_settings.dart';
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
    },
  };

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
        paper: pick(PaperSize.values, p['paper'], i.paper),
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
      ),
    );
  }
}
