import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';

void main() {
  // FT-038 : nouvel accent violet (#7c5cf0), maquette refs/identity.
  const violet = Color(0xFF7C5CF0);

  test('AC-1 - light accent tokens are violet', () {
    expect(ForgeColors.light.pr, violet);
    expect(ForgeColors.light.prt, violet);
    expect(ForgeColors.light.prbg, const Color(0xFFF1EEFE));
  });

  test('AC-2 - dark accent tokens are violet', () {
    expect(ForgeColors.dark.pr, violet);
    expect(ForgeColors.dark.prt, const Color(0xFFC3B5FB));
    expect(ForgeColors.dark.prbg, const Color(0x387C5CF0));
  });

  test('AC-3 - non-accent tokens are unchanged', () {
    // Garde-fou : seul l'accent bascule (FT-038).
    expect(ForgeColors.light.bg, const Color(0xFFF8F9FC));
    expect(ForgeColors.light.er, const Color(0xFFFF334C));
    expect(ForgeColors.dark.bg, const Color(0xFF161A2B));
    expect(ForgeColors.dark.ok, const Color(0xFF64D3C5));
  });
}
