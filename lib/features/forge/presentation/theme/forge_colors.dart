import '../../domain/game/game_id.dart';

import 'package:flutter/material.dart';

import 'game_accents.dart';

/// Tokens Forge (FT-091) : `refs/maquette/forge-1-charte.dc.html`, bloc
/// « Tokens » (Forge v3) et variables `[data-ds="F"]`, avec les arbitrages
/// de la spec (§ Couleurs). Un jeu par thème, exposé en ThemeExtension. Les
/// noms de FT-038 sont gardés.
@immutable
class ForgeColors extends ThemeExtension<ForgeColors> {
  const ForgeColors({
    required this.bg,
    required this.sf,
    required this.sf2,
    required this.hl,
    required this.bd,
    required this.fg1,
    required this.fg2,
    required this.fg3,
    required this.fg4,
    required this.pr,
    required this.prt,
    required this.prbg,
    required this.onAccent,
    required this.ok,
    required this.okbg,
    required this.wa,
    required this.wabg,
    required this.er,
    required this.erbg,
    required this.onError,
    required this.scrim,
    required this.tip,
    required this.tipFg,
    required this.shim,
    required this.paper,
    required this.ink,
    required this.pln,
    required this.strokes,
    required this.shadow,
    required this.hoverShadow,
  });

  /// L'orange des icônes (application, favicon, chargement web), qui ne
  /// suivent pas le jeu. Le logo affiché dans l'app prend l'accent du jeu
  /// (FT-120).
  static const Color brand = Color(0xFFFF8C1A);

  /// Les couleurs du thème [brightness] avec l'accent du jeu [game]
  /// (FT-114, maquette `refs/multi-jeux/maquette` § 5). Magic garde
  /// l'accent Forge ; les couleurs d'état et le texte sur l'accent ne
  /// changent pas. Les teintes de chaque jeu : `game_accents.dart`.
  static ForgeColors forGame(Brightness brightness, GameId game) {
    final dark = brightness == Brightness.dark;
    final base = dark ? ForgeColors.dark : ForgeColors.light;
    final accent = gameAccent(game);
    if (accent == null) return base;
    return base.copyWith(
      pr: dark ? accent.dark : accent.light,
      prt: dark ? accent.dark : accent.lightText,
      prbg: dark ? accent.darkBackground : accent.lightBackground,
      strokes: dark ? accent.dark : accent.lightText,
    );
  }

  static const light = ForgeColors(
    bg: Color(0xFFE9E3D8),
    sf: Color(0xFFF6F2EA),
    sf2: Color(0xFFDED6C8),
    // Dérivé : Forge n'a pas de token de survol.
    hl: Color(0xFFD5CCBC),
    bd: Color(0xFFCDC3B3),
    fg1: Color(0xFF14110D),
    fg2: Color(0xFF14110D),
    fg3: Color(0xFF5C5347),
    fg4: Color(0x995C5347),
    pr: Color(0xFFFF8C1A),
    prt: Color(0xFFA8480A),
    prbg: Color(0xFFFFE1C2),
    onAccent: Color(0xFF140A02),
    // Bloc de tokens (AA) ; le CSS de la page indique #2E7D4F, sous AA.
    ok: Color(0xFF276D44),
    okbg: Color(0xFFD9EBDF),
    // Bloc de tokens (AA) ; le CSS de la page indique #9A6A00, sous AA.
    wa: Color(0xFF835900),
    // Dérivé (absent de la maquette).
    wabg: Color(0xFFFCEDCB),
    er: Color(0xFFC0262D),
    // Dérivé (absent de la maquette).
    erbg: Color(0xFFF7E4E4),
    onError: Color(0xFFFFFFFF),
    scrim: Color(0x8C0E0D0B),
    tip: Color(0xFF14110D),
    tipFg: Color(0xFFF3EEE4),
    shim: Color(0x8CFFFFFF),
    paper: Color(0xFFF2EDE4),
    ink: Color(0xFF14110D),
    pln: Color(0x2414110D),
    strokes: Color(0xFFA8480A),
    shadow: Color.fromRGBO(20, 17, 13, .18),
    hoverShadow: Color.fromRGBO(20, 17, 13, .18),
  );

  static const dark = ForgeColors(
    bg: Color(0xFF0E0D0B),
    sf: Color(0xFF191714),
    sf2: Color(0xFF24211C),
    hl: Color(0xFF302C26),
    bd: Color(0xFF34302A),
    fg1: Color(0xFFF3EEE4),
    fg2: Color(0xFFF3EEE4),
    fg3: Color(0xFFA89F90),
    fg4: Color(0x99A89F90),
    pr: Color(0xFFFF8C1A),
    prt: Color(0xFFFF9A33),
    prbg: Color(0xFF3A1E08),
    onAccent: Color(0xFF140A02),
    ok: Color(0xFF6FCF8E),
    okbg: Color(0xFF14291C),
    wa: Color(0xFFF5C451),
    wabg: Color(0xFF2E2715),
    er: Color(0xFFF2545B),
    erbg: Color(0xFF2E1716),
    onError: Color(0xFF0E0D0B),
    scrim: Color(0x8C0E0D0B),
    tip: Color(0xFFF3EEE4),
    tipFg: Color(0xFF14110D),
    shim: Color(0x24FFFFFF),
    paper: Color(0xFFF2EDE4),
    ink: Color(0xFF14110D),
    pln: Color(0x2414110D),
    strokes: Color(0xFFFF8C1A),
    shadow: Color.fromRGBO(0, 0, 0, .45),
    hoverShadow: Color.fromRGBO(0, 0, 0, .55),
  );

  final Color bg;
  final Color sf;
  final Color sf2;

  /// Survol et ligne active uniquement (FT-091) ; les filets sont en [bd].
  final Color hl;
  final Color bd;
  final Color fg1;

  /// Alias de [fg1] (Forge a deux niveaux de texte ; dette FT-091).
  final Color fg2;
  final Color fg3;

  /// Désactivé, placeholder : `tx2` à 60 % (opacité `.dis`).
  final Color fg4;

  /// Accent en aplat. Réservé (FT-091) : action principale, en cours, progression.
  final Color pr;

  /// Accent en texte.
  final Color prt;

  /// Fond teinté d'accent.
  final Color prbg;

  /// Texte sur [pr] (`--acfg`).
  final Color onAccent;
  final Color ok;
  final Color okbg;
  final Color wa;
  final Color wabg;
  final Color er;
  final Color erbg;

  /// Texte sur [er] (bouton destructif).
  final Color onError;
  final Color scrim;

  /// Infobulle (FT-009), en inverse.
  final Color tip;
  final Color tipFg;

  /// Balayage des squelettes (FT-009).
  final Color shim;

  /// Papier de la planche imprimée, identique dans les deux thèmes.
  final Color paper;

  /// Encre de la planche imprimée.
  final Color ink;

  /// Traits de la planche (pointillés, cellules).
  final Color pln;

  /// FT-128 (Q5) : traits de l'accueil (`WebStrokes`) — `pr` en sombre,
  /// `prt` en clair. Dans l'extension pour se fondre avec le thème (MA14) :
  /// `Theme.of(context).brightness` bascule à mi-fondu.
  final Color strokes;

  /// FT-128 (Q5) : couleur de l'unique ombre (`--sh`, `ForgeShadow`).
  final Color shadow;

  /// FT-128 (Q5) : couleur de l'ombre courte de survol (MA11).
  final Color hoverShadow;

  static ForgeColors of(BuildContext context) =>
      Theme.of(context).extension<ForgeColors>()!;

  @override
  ForgeColors copyWith({
    Color? bg,
    Color? sf,
    Color? sf2,
    Color? hl,
    Color? bd,
    Color? fg1,
    Color? fg2,
    Color? fg3,
    Color? fg4,
    Color? pr,
    Color? prt,
    Color? prbg,
    Color? onAccent,
    Color? ok,
    Color? okbg,
    Color? wa,
    Color? wabg,
    Color? er,
    Color? erbg,
    Color? onError,
    Color? scrim,
    Color? tip,
    Color? tipFg,
    Color? shim,
    Color? paper,
    Color? ink,
    Color? pln,
    Color? strokes,
    Color? shadow,
    Color? hoverShadow,
  }) => ForgeColors(
    bg: bg ?? this.bg,
    sf: sf ?? this.sf,
    sf2: sf2 ?? this.sf2,
    hl: hl ?? this.hl,
    bd: bd ?? this.bd,
    fg1: fg1 ?? this.fg1,
    fg2: fg2 ?? this.fg2,
    fg3: fg3 ?? this.fg3,
    fg4: fg4 ?? this.fg4,
    pr: pr ?? this.pr,
    prt: prt ?? this.prt,
    prbg: prbg ?? this.prbg,
    onAccent: onAccent ?? this.onAccent,
    ok: ok ?? this.ok,
    okbg: okbg ?? this.okbg,
    wa: wa ?? this.wa,
    wabg: wabg ?? this.wabg,
    er: er ?? this.er,
    erbg: erbg ?? this.erbg,
    onError: onError ?? this.onError,
    scrim: scrim ?? this.scrim,
    tip: tip ?? this.tip,
    tipFg: tipFg ?? this.tipFg,
    shim: shim ?? this.shim,
    paper: paper ?? this.paper,
    ink: ink ?? this.ink,
    pln: pln ?? this.pln,
    strokes: strokes ?? this.strokes,
    shadow: shadow ?? this.shadow,
    hoverShadow: hoverShadow ?? this.hoverShadow,
  );

  @override
  ForgeColors lerp(ForgeColors? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return ForgeColors(
      bg: l(bg, other.bg),
      sf: l(sf, other.sf),
      sf2: l(sf2, other.sf2),
      hl: l(hl, other.hl),
      bd: l(bd, other.bd),
      fg1: l(fg1, other.fg1),
      fg2: l(fg2, other.fg2),
      fg3: l(fg3, other.fg3),
      fg4: l(fg4, other.fg4),
      pr: l(pr, other.pr),
      prt: l(prt, other.prt),
      prbg: l(prbg, other.prbg),
      onAccent: l(onAccent, other.onAccent),
      ok: l(ok, other.ok),
      okbg: l(okbg, other.okbg),
      wa: l(wa, other.wa),
      wabg: l(wabg, other.wabg),
      er: l(er, other.er),
      erbg: l(erbg, other.erbg),
      onError: l(onError, other.onError),
      scrim: l(scrim, other.scrim),
      tip: l(tip, other.tip),
      tipFg: l(tipFg, other.tipFg),
      shim: l(shim, other.shim),
      paper: l(paper, other.paper),
      ink: l(ink, other.ink),
      pln: l(pln, other.pln),
      strokes: l(strokes, other.strokes),
      shadow: l(shadow, other.shadow),
      hoverShadow: l(hoverShadow, other.hoverShadow),
    );
  }
}
