import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import '../widgets/card_tile.dart';
import 'web_card_tile.dart';
import 'web_formats.dart';
import 'web_hero.dart';

/// FT-089 : vitrine de l'accueil (A1) — planche A4 avec ses repères de coupe,
/// éventail de cartes, Invasion of Tolvada qui se retourne. Décor exclu de
/// l'arbre sémantique. Cadre de 540 × 440, réduit si la colonne est plus
/// étroite. [animate] faux : ni montée, ni retournement, aucun `Ticker`.
class WebShowcase extends StatefulWidget {
  const WebShowcase({
    super.key = ForgeKeys.webShowcase,
    required this.thumbnailImage,
    required this.animate,
  });

  final ThumbnailImage thumbnailImage;
  final bool animate;

  static const Size size = Size(540, 440);

  @override
  State<WebShowcase> createState() => _WebShowcaseState();
}

class _WebShowcaseState extends State<WebShowcase>
    with TickerProviderStateMixin {
  AnimationController? _rise;
  AnimationController? _flip;

  @override
  void initState() {
    super.initState();
    if (widget.animate) _start();
  }

  @override
  void didUpdateWidget(WebShowcase old) {
    super.didUpdateWidget(old);
    if (widget.animate != old.animate) {
      if (widget.animate) {
        _start();
      } else {
        _stop();
      }
    }
  }

  void _start() {
    _rise ??= AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _flip ??= AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
  }

  void _stop() {
    _rise?.dispose();
    _flip?.dispose();
    _rise = null;
    _flip = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  /// Angle du retournement au temps [t] du cycle : recto de 0 à 36 %,
  /// demi-tour jusqu'à 50 %, verso jusqu'à 86 %, demi-tour jusqu'à 100 %.
  static double flipAngle(double t) {
    double ease(double x) => Curves.easeInOut.transform(x.clamp(0, 1));
    if (t < .36) return 0;
    if (t < .5) return math.pi * ease((t - .36) / .14);
    if (t < .86) return math.pi;
    return math.pi + math.pi * ease((t - .86) / .14);
  }

  @override
  Widget build(BuildContext context) {
    final thumbs = widget.thumbnailImage;
    Widget card(WebShowcaseCard c, {double radius = 9, double nameSize = 11}) =>
        WebCardTile(
          name: c.name,
          image: thumbs(c.image),
          radius: radius,
          nameSize: nameSize,
        );
    const shadow = [
      BoxShadow(
        color: Color.fromRGBO(25, 30, 37, .30),
        blurRadius: 30,
        offset: Offset(0, 14),
      ),
    ];
    Widget fanCard(Widget child) => Container(
      width: 150,
      height: 210,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(9),
        boxShadow: shadow,
      ),
      child: child,
    );
    Widget placed(double left, double top, double degrees, Widget child) =>
        Positioned(
          left: left,
          top: top,
          child: Transform.rotate(
            angle: degrees * math.pi / 180,
            alignment: const Alignment(0, 1.3),
            child: child,
          ),
        );

    final sheet = _Sheet(
      cards: [
        for (final c in webShowcaseSheet) card(c, radius: 0, nameSize: 7),
      ],
    );
    final rise = _rise;
    final animatedSheet = rise == null
        ? sheet
        : AnimatedBuilder(
            animation: rise,
            builder: (context, child) {
              final v = const Cubic(.2, .7, .2, 1).transform(rise.value);
              return Opacity(
                opacity: v,
                child: Transform.translate(
                  offset: Offset(0, 18 * (1 - v)),
                  child: child,
                ),
              );
            },
            child: sheet,
          );

    final front = fanCard(card(webShowcaseFlipFront));
    final backCard = fanCard(card(webShowcaseFlipBack));
    final flip = _flip;
    final tolvada = flip == null
        ? front
        : AnimatedBuilder(
            animation: flip,
            builder: (context, _) {
              final a = flipAngle(flip.value);
              final back = math.cos(a) < 0;
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 1 / 900)
                  ..rotateY(back ? a - math.pi : a),
                // Les deux faces restent montées (`IndexedStack`) : le verso
                // se charge dès le départ, et chaque face garde sa propre
                // image (sinon `gaplessPlayback` montrerait encore le recto
                // au premier retournement).
                child: IndexedStack(
                  index: back ? 1 : 0,
                  children: [front, backCard],
                ),
              );
            },
          );

    return ExcludeSemantics(
      child: IgnorePointer(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox.fromSize(
            size: WebShowcase.size,
            child: WebHeroBackground(
              radius: BorderRadius.circular(20),
              child: Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  Positioned(
                    left: 34,
                    top: 44,
                    child: Transform.rotate(
                      angle: -7 * math.pi / 180,
                      child: animatedSheet,
                    ),
                  ),
                  for (final (i, (l, t, r)) in const [
                    (214.0, 128.0, -15.0),
                    (262.0, 106.0, -5.0),
                    (318.0, 100.0, 5.0),
                  ].indexed)
                    placed(l, t, r, fanCard(card(webShowcaseFan[i]))),
                  placed(372, 96, 13, tolvada),
                  const Positioned(
                    left: 22,
                    bottom: 18,
                    child: _Pill(
                      leading: Icon(ForgeIcons.scissors, size: 14),
                      text: 'A4 · fond perdu · repères de coupe',
                    ),
                  ),
                  const Positioned(
                    right: 18,
                    top: 18,
                    child: _Pill(code: 'MOM 241', text: 'recto / verso'),
                  ),
                  // Liseré intérieur `hl`.
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: ForgeColors.of(context).hl),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Planche A4 : papier blanc et repères `#303441` dans les deux thèmes (une
/// feuille imprimée, pas l'interface).
class _Sheet extends StatelessWidget {
  const _Sheet({required this.cards});

  final List<Widget> cards;

  static const _mark = Color(0xFF303441);

  @override
  Widget build(BuildContext context) {
    const cellW = 212 / 3;
    const cellH = 297 / 3;
    return Container(
      width: 236,
      height: 334,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(3),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(25, 30, 37, .28),
            blurRadius: 40,
            offset: Offset(0, 18),
          ),
          BoxShadow(color: Color.fromRGBO(25, 30, 37, .08), spreadRadius: 1),
        ],
      ),
      child: Stack(
        children: [
          for (var i = 0; i < cards.length; i++)
            Positioned(
              left: 12 + (i % 3) * cellW,
              top: 18 + (i ~/ 3) * cellH,
              width: cellW,
              height: cellH,
              child: cards[i],
            ),
          for (final x in const [12.0, 12 + 212 / 3, 12 + 424 / 3, 224.0])
            for (final y in const [6.0, 318.0])
              Positioned(
                left: x - .5,
                top: y,
                width: 1,
                height: 9,
                child: const ColoredBox(color: _mark),
              ),
          for (final y in const [18.0, 117.0, 216.0, 315.0])
            for (final x in const [1.0, 227.0])
              Positioned(
                left: x,
                top: y - .5,
                width: 8,
                height: 1,
                child: const ColoredBox(color: _mark),
              ),
          Positioned(
            right: 10,
            bottom: 4,
            child: Text(
              'A4 · 1/3',
              style: ForgeText.mono(6.5, color: const Color(0xFF57617A)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, this.leading, this.code});

  final String text;
  final Widget? leading;
  final String? code;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final code = this.code;
    return Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: c.sf,
        borderRadius: BorderRadius.circular(9999),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(25, 30, 37, .15),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: IconTheme(
        data: IconThemeData(color: c.prt, size: 14),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            ?leading,
            if (code != null)
              Text(code, style: ForgeText.mono(11, color: c.prt)),
            Text(
              text,
              style: ForgeText.ui(12, color: c.fg1, weight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}
