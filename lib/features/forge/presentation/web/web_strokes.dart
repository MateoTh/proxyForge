import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/game/game_id.dart';
import '../forge_keys.dart';
import '../motion/theme_motion.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_motion.dart';

/// Signature d'accueil du web (FT-105, charte page 1) : quelques barres
/// orange en diagonale à 24°, en fond, rognées à leur zone. `pr` en sombre,
/// `prt` en clair ([ForgeColors.strokes], qui se fond avec le thème : MA14,
/// Q5). Hors sémantique et hors pointeur.
///
/// FT-128 (MA10) : quand le jeu change (lu sous [ThemeFade], donc aussi sur
/// l'accueil du téléphone, P8, sans rien lui passer), les traits s'effacent
/// par le bas en 300 ms pendant que les nouveaux se redessinent de bas en
/// haut en 300 ms, à partir de 100 ms (200 ms de chevauchement, 400 ms en
/// tout), dans la couleur finale. Moins de mouvement, ou luminosité seule :
/// pas de redessin, la couleur suit le fondu du thème.
class WebStrokes extends StatefulWidget {
  const WebStrokes({
    super.key,
    required this.bars,
    this.length = 1500,
    this.zoneKey = ForgeKeys.webStrokes,
    this.reference,
  });

  /// FT-111 : largeur de zone de la maquette (620 pour [wide]) ; au-delà,
  /// les barres grandissent en proportion, jamais en dessous. `null` :
  /// tailles fixes.
  final double? reference;

  /// Zone de la maquette à 1280 : de x = 660 au bord droit.
  static const double wideReference = 620;

  /// Clé de la zone rognée, sous `IgnorePointer` et `ExcludeSemantics`.
  final Key zoneKey;

  /// Ordinateur (W1 à W6) : zone à partir de x = 660.
  static const List<(double, double)> wide = [
    (170, 2),
    (270, 10),
    (314, 2),
    (490, 22),
    (545, 2),
    (690, 5),
  ];

  /// Téléphone (W8) : zone à partir de y = 160.
  static const List<(double, double)> phone = [
    (40, 2),
    (110, 8),
    (230, 16),
    (275, 2),
    (330, 4),
  ];

  static const double _angle = 24 * math.pi / 180;

  /// (x, largeur) de chaque barre dans la zone.
  final List<(double, double)> bars;
  final double length;

  /// MA10 : effacement puis redessin, chevauchés.
  static final Duration redraw =
      ForgeMotion.strokesOut +
      ForgeMotion.strokesIn -
      ForgeMotion.strokesOverlap;

  @override
  State<WebStrokes> createState() => _WebStrokesState();
}

class _WebStrokesState extends State<WebStrokes>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = ForgeMotion.controller(
    vsync: this,
    duration: WebStrokes.redraw,
    value: 1,
  );
  late final Animation<double> _out = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      0,
      _fraction(ForgeMotion.strokesOut),
      curve: ForgeMotion.curve,
    ),
  );
  late final Animation<double> _in = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      1 - _fraction(ForgeMotion.strokesIn),
      1,
      curve: ForgeMotion.curve,
    ),
  );
  GameId? _game;
  Color? _old;
  Color? _new;

  static double _fraction(Duration d) =>
      d.inMicroseconds / WebStrokes.redraw.inMicroseconds;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final target = ThemeFade.maybeTargetOf(context);
    final game = target?.game;
    final previous = _game;
    _game = game;
    if (target == null) return;
    if (previous != null &&
        game != previous &&
        !ForgeMotion.reducedOf(context)) {
      // Couleur affichée à l'instant du changement (début du fondu).
      _old = ForgeColors.of(context).strokes;
      _new = target.colors.strokes;
      _controller.forward(from: 0);
    } else if (_controller.value < 1) {
      // Luminosité changée pendant le redessin : la couleur finale suit.
      _new = target.colors.strokes;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final live = ForgeColors.of(context).strokes;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: ClipRect(
          key: widget.zoneKey,
          child: LayoutBuilder(
            builder: (context, box) {
              final ref = widget.reference;
              final s = ref == null || !box.maxWidth.isFinite
                  ? 1.0
                  : math.max(1.0, box.maxWidth / ref);
              // FT-111 : assez longues pour couvrir la zone à 24°.
              final cover = box.maxHeight.isFinite
                  ? (box.maxHeight + 300) / math.cos(WebStrokes._angle) + 300
                  : 0.0;
              final height = math.max(widget.length, cover);
              Widget bars(Color color) => Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final (x, width) in widget.bars)
                    Positioned(
                      left: x * s,
                      top: -300,
                      width: width * s,
                      height: height,
                      child: Transform.rotate(
                        angle: WebStrokes._angle,
                        child: ColoredBox(color: color),
                      ),
                    ),
                ],
              );
              return AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final old = _old, fresh = _new;
                  if (_controller.value >= 1 || old == null || fresh == null) {
                    return bars(live);
                  }
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: ClipRect(
                          key: ThemeMotionKeys.strokesOut,
                          clipper: StrokeClip(bottom: _out.value),
                          child: bars(old),
                        ),
                      ),
                      Positioned.fill(
                        child: ClipRect(
                          key: ThemeMotionKeys.strokesIn,
                          clipper: StrokeClip(top: 1 - _in.value),
                          child: bars(fresh),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
