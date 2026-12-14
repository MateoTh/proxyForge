import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/forge_motion.dart';

/// FT-128 (MA6) : clés des animations de l'écran Terminé.
abstract final class DoneMotionKeys {
  /// Opacité de la planche [index].
  static ValueKey<String> sheetFade(int index) =>
      ValueKey('done-sheet-fade-$index');

  /// Glissement vers le haut de la planche [index].
  static ValueKey<String> sheetSlide(int index) =>
      ValueKey('done-sheet-slide-$index');

  /// La coche du statut, révélée par un `ClipRect`.
  static const check = ValueKey('done-check');

  /// Les boutons (desktop : ceux de l'en-tête ; téléphone : le pied).
  static const buttons = ValueKey('done-buttons');
}

/// Le minutage de MA6, en millisecondes depuis l'arrivée sur Terminé.
class DoneTimeline {
  /// Mouvement normal : planches 250 ms, cascade 120 ms resserrée au-delà
  /// de trois pour que la dernière parte au plus tard à 240 ms (P3) ; puis
  /// la coche 350 ms ; puis les boutons 250 ms. Moins de mouvement :
  /// planches ensemble en 100 ms, coche entière, puis boutons en 100 ms.
  factory DoneTimeline(int sheets, {required bool reduced}) {
    if (reduced) {
      final fade = ForgeMotion.reduced.inMilliseconds;
      return DoneTimeline._(
        sheetGap: 0,
        sheet: fade,
        sheetsEnd: sheets == 0 ? 0 : fade,
        check: 0,
        buttons: fade,
        reduced: true,
      );
    }
    final sheet = ForgeMotion.doneSheet.inMilliseconds;
    final cascade = ForgeMotion.doneCascade.inMilliseconds.toDouble();
    // Plafond de départ de la dernière planche : deux écarts (240 ms).
    final cap = cascade * 2;
    final gap = sheets <= 1 ? 0.0 : math.min(cascade, cap / (sheets - 1));
    return DoneTimeline._(
      sheetGap: gap,
      sheet: sheet,
      sheetsEnd: sheets == 0 ? 0 : gap * (sheets - 1) + sheet,
      check: ForgeMotion.doneCheck.inMilliseconds,
      buttons: ForgeMotion.doneButtons.inMilliseconds,
      reduced: false,
    );
  }

  const DoneTimeline._({
    required this.sheetGap,
    required this.sheet,
    required this.sheetsEnd,
    required this.check,
    required this.buttons,
    required this.reduced,
  });

  final double sheetGap;
  final int sheet;
  final num sheetsEnd;

  /// Durée du tracé de la coche (0 : entière dès le début).
  final int check;
  final int buttons;
  final bool reduced;

  num get checkStart => reduced ? 0 : sheetsEnd;
  num get buttonsStart => reduced ? sheetsEnd : checkStart + check;
  num get total => buttonsStart + buttons;

  /// Départ de la planche [index].
  double sheetStart(int index) => sheetGap * index;
}

/// Ce que l'écran Terminé anime : chaque planche, la coche, les boutons.
abstract interface class DoneMotion {
  /// La planche [index] arrive à sa place : fondu et 16 px vers le haut.
  Widget sheet(int index, Widget child);

  /// La coche du statut se trace de gauche à droite.
  Widget check(Widget child);

  /// Les boutons apparaissent en fondu, cliquables dès la première image.
  Widget buttons(Widget child);
}

/// FT-128 (MA6) : la séquence de Terminé — les planches arrivent à leur
/// place (pas de pile, P10), puis la coche se trace, puis les boutons
/// (Q1 : séquence gardée). Tout est dans l'arbre et actif dès la première
/// image : rien n'ignore le pointeur. Rejouée seulement pour un nouveau
/// résultat ([outcome], par identité) : un retour sur Terminé sans
/// changement s'affiche directement.
class DoneSequence extends StatefulWidget {
  const DoneSequence({
    super.key,
    required this.outcome,
    required this.sheetCount,
    required this.builder,
  });

  /// Le résultat montré ; `null` : rien à animer.
  final Object? outcome;
  final int sheetCount;
  final Widget Function(BuildContext context, DoneMotion motion) builder;

  /// Les résultats déjà montrés (par identité).
  static Expando<bool> _shown = Expando('done-shown');

  /// Oublie les résultats déjà montrés (tests).
  @visibleForTesting
  static void forgetShown() => _shown = Expando('done-shown');

  @override
  State<DoneSequence> createState() => _DoneSequenceState();
}

class _DoneSequenceState extends State<DoneSequence>
    with SingleTickerProviderStateMixin
    implements DoneMotion {
  late final AnimationController _controller = ForgeMotion.controller(
    vsync: this,
    duration: const Duration(milliseconds: 1),
    value: 1,
  );
  DoneTimeline _timeline = DoneTimeline(0, reduced: false);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _play();
  }

  @override
  void didUpdateWidget(DoneSequence old) {
    super.didUpdateWidget(old);
    if (!identical(old.outcome, widget.outcome)) _play();
  }

  void _play() {
    final outcome = widget.outcome;
    if (outcome == null || DoneSequence._shown[outcome] == true) {
      _controller.value = 1;
      return;
    }
    DoneSequence._shown[outcome] = true;
    _timeline = DoneTimeline(
      widget.sheetCount,
      reduced: ForgeMotion.reducedOf(context),
    );
    _controller.duration = Duration(milliseconds: _timeline.total.ceil());
    _controller.value = 0;
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Avancement (courbe commune) d'un segment de [start] à [start] +
  /// [length] ms.
  double _segment(num start, num length) {
    if (length <= 0) return 1;
    final total = _controller.duration!.inMilliseconds;
    final t = (_controller.value * total - start) / length;
    // Arrondi du produit : la fin d'un segment vaut exactement 1.
    if (t >= 1 - 1e-6) return 1;
    return ForgeMotion.curve.transform(t.clamp(0.0, 1.0));
  }

  @override
  Widget sheet(int index, Widget child) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) {
      final k = _controller.value >= 1
          ? 1.0
          : _segment(_timeline.sheetStart(index), _timeline.sheet);
      final dy = _timeline.reduced ? 0.0 : ForgeMotion.stepOffset * (1 - k);
      return Transform.translate(
        key: DoneMotionKeys.sheetSlide(index),
        offset: Offset(0, dy),
        child: Opacity(
          key: DoneMotionKeys.sheetFade(index),
          opacity: k,
          child: child,
        ),
      );
    },
    child: child,
  );

  @override
  Widget check(Widget child) => ClipRect(
    key: DoneMotionKeys.check,
    clipper: _RevealClipper(this, _controller),
    child: child,
  );

  /// Part révélée de la coche.
  double get _checkReveal => _controller.value >= 1
      ? 1
      : _segment(_timeline.checkStart, _timeline.check);

  @override
  Widget buttons(Widget child) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) => Opacity(
      key: DoneMotionKeys.buttons,
      opacity: _controller.value >= 1
          ? 1
          : _segment(_timeline.buttonsStart, _timeline.buttons),
      child: child,
    ),
    child: child,
  );

  @override
  Widget build(BuildContext context) => widget.builder(context, this);
}

/// Révèle la coche de gauche à droite ; entière à la fin (aucun rognage :
/// le glyphe est celui de toujours, au pixel).
class _RevealClipper extends CustomClipper<Rect> {
  _RevealClipper(this._state, Listenable repaint) : super(reclip: repaint);

  final _DoneSequenceState _state;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * _state._checkReveal, size.height);

  @override
  bool shouldReclip(_RevealClipper old) => !identical(old._state, _state);
}
