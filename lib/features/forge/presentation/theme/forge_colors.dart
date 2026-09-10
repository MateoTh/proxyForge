import 'package:flutter/material.dart';

/// Tokens de la maquette (`refs/forge-ui/maquette/proxyforge.dc.html`,
/// `[data-theme=light|dark]`). Un jeu par thème, exposé en ThemeExtension.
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
    required this.ok,
    required this.okbg,
    required this.wa,
    required this.wabg,
    required this.er,
    required this.erbg,
    required this.scrim,
    required this.tip,
    required this.tipFg,
    required this.shim,
  });

  static const light = ForgeColors(
    bg: Color(0xFFF8F9FC),
    sf: Color(0xFFFFFFFF),
    sf2: Color(0xFFF8F9FC),
    hl: Color(0xFFE1E7F2),
    bd: Color(0xFFC5CDDD),
    fg1: Color(0xFF303441),
    fg2: Color(0xFF303441),
    fg3: Color(0xFF57617A),
    fg4: Color(0xFF7A879E),
    // FT-038 : accent violet.
    pr: Color(0xFF7C5CF0),
    prt: Color(0xFF7C5CF0),
    prbg: Color(0xFFF1EEFE),
    ok: Color(0xFF2BA198),
    okbg: Color(0xFFEEF7F5),
    wa: Color(0xFFF59E0B),
    wabg: Color(0xFFFFFBEB),
    er: Color(0xFFFF334C),
    erbg: Color(0xFFFFF3F5),
    scrim: Color(0x66161A2B),
    tip: Color(0xFF303441),
    tipFg: Color(0xFFFFFFFF),
    shim: Color(0x8CFFFFFF),
  );

  static const dark = ForgeColors(
    bg: Color(0xFF161A2B),
    sf: Color(0xFF1C1D24),
    sf2: Color(0xFF303441),
    hl: Color(0xFF303441),
    bd: Color(0xFF434B5D),
    fg1: Color(0xFFF8F9FC),
    fg2: Color(0xFFE1E7F2),
    fg3: Color(0xFFAEB9CF),
    fg4: Color(0xFF96A4C1),
    // FT-038 : accent violet.
    pr: Color(0xFF7C5CF0),
    prt: Color(0xFFC3B5FB),
    prbg: Color(0x387C5CF0),
    ok: Color(0xFF64D3C5),
    okbg: Color(0x242BA198),
    wa: Color(0xFFFED173),
    wabg: Color(0x24F59E0B),
    er: Color(0xFFFF9DA9),
    erbg: Color(0x24FF334C),
    scrim: Color(0x8C000000),
    tip: Color(0xFFF8F9FC),
    tipFg: Color(0xFF161A2B),
    shim: Color(0x24FFFFFF),
  );

  final Color bg;
  final Color sf;
  final Color sf2;
  final Color hl;
  final Color bd;
  final Color fg1;
  final Color fg2;
  final Color fg3;
  final Color fg4;
  final Color pr;
  final Color prt;
  final Color prbg;
  final Color ok;
  final Color okbg;
  final Color wa;
  final Color wabg;
  final Color er;
  final Color erbg;
  final Color scrim;

  /// Infobulle (FT-009).
  final Color tip;
  final Color tipFg;

  /// Balayage des squelettes (FT-009).
  final Color shim;

  static ForgeColors of(BuildContext context) =>
      Theme.of(context).extension<ForgeColors>()!;

  @override
  ForgeColors copyWith() => this;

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
      ok: l(ok, other.ok),
      okbg: l(okbg, other.okbg),
      wa: l(wa, other.wa),
      wabg: l(wabg, other.wabg),
      er: l(er, other.er),
      erbg: l(erbg, other.erbg),
      scrim: l(scrim, other.scrim),
      tip: l(tip, other.tip),
      tipFg: l(tipFg, other.tipFg),
      shim: l(shim, other.shim),
    );
  }
}
