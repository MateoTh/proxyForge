import 'package:flutter/material.dart';

import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';

/// Compteur `−` · valeur · `+` des jetons (FT-029, FT-103), sorti de
/// `token_section.dart` pour le panneau et la feuille d'une carte (FT-134) :
/// cadre 1 px `bd`, rayon 0, valeur mono. Desktop : cases de 22, icônes 12,
/// zones de clic [hitWidth] × [hitHeight] ; tactile ([touch]) : cases de
/// [touchSize] (36 pour les jetons, 40 pour la feuille d'une carte),
/// icônes 16, zones de clic égales aux cases. « − » est inerte à 1 ;
/// [onQty] `null` : tout est inerte et grisé.
class CopiesStepper extends StatelessWidget {
  const CopiesStepper({
    super.key,
    required this.minusKey,
    required this.plusKey,
    required this.qty,
    required this.onQty,
    this.touch = false,
    this.touchSize = hitHeight,
    this.valuePadding = 6,
    this.semanticsLabel,
    this.minusLabel,
    this.plusLabel,
  });

  static const double hitHeight = 36;
  static const double hitWidth = 28;

  final Key minusKey;
  final Key plusKey;
  final int qty;
  final ValueChanged<int>? onQty;
  final bool touch;
  final double touchSize;

  /// Marge de part et d'autre de la valeur (12 dans la feuille d'une carte,
  /// maquette QB6).
  final double valuePadding;

  /// Lecteur d'écran (FT-134) : « Exemplaires : 4 », « Retirer un
  /// exemplaire », « Ajouter un exemplaire ».
  final String? semanticsLabel;
  final String? minusLabel;
  final String? plusLabel;

  double get height => touch ? touchSize : hitHeight;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final canMinus = qty > 1 && onQty != null;
    final canPlus = onQty != null;
    final cell = touch ? touchSize : 22.0;
    Widget glyph(IconData icon, bool active) => SizedBox(
      width: cell,
      child: Icon(icon, size: touch ? 16 : 12, color: active ? c.fg1 : c.fg3),
    );
    Widget hit(Key key, bool active, VoidCallback onTap, String? label) =>
        Semantics(
          button: true,
          enabled: active,
          label: label,
          child: MouseRegion(
            cursor: active ? SystemMouseCursors.click : MouseCursor.defer,
            child: GestureDetector(
              key: key,
              behavior: HitTestBehavior.opaque,
              onTap: active ? onTap : null,
              child: SizedBox(width: touch ? cell : hitWidth, height: height),
            ),
          ),
        );
    final divider = VerticalDivider(width: 1, thickness: 1, color: c.bd);
    final value = ForgeText.mono(
      touch ? ForgeSize.body : ForgeSize.caption,
      color: onQty == null ? c.fg3 : c.fg1,
    );
    return Semantics(
      label: semanticsLabel,
      container: semanticsLabel != null,
      child: SizedBox(
        height: height,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              height: cell,
              decoration: BoxDecoration(border: Border.all(color: c.bd)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  glyph(ForgeIcons.minus, canMinus),
                  divider,
                  ConstrainedBox(
                    constraints: BoxConstraints(minWidth: cell),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: valuePadding),
                      child: Center(
                        widthFactor: 1,
                        child: Text('$qty', style: value),
                      ),
                    ),
                  ),
                  divider,
                  glyph(ForgeIcons.plus, canPlus),
                ],
              ),
            ),
            Positioned(
              left: 0,
              top: 0,
              child: hit(minusKey, canMinus, () => onQty!(qty - 1), minusLabel),
            ),
            Positioned(
              right: 0,
              top: 0,
              child: hit(plusKey, canPlus, () => onQty!(qty + 1), plusLabel),
            ),
          ],
        ),
      ),
    );
  }
}
