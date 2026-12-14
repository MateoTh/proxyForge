import 'package:flutter/material.dart';

import '../theme/forge_motion.dart';
import '../widgets/running_view.dart' show RunTileLook;

/// FT-128 (MA5) : clés des animations de l'écran En cours.
abstract final class RunningMotionKeys {
  /// Opacité animée de la vignette [index] de la grille.
  static ValueKey<String> tileFade(int index) =>
      ValueKey('run-tile-fade-$index');

  /// Échelle animée de la vignette [index] de la grille.
  static ValueKey<String> tileScale(int index) =>
      ValueKey('run-tile-scale-$index');
}

/// Opacité d'une vignette grisée (en attente d'upscale).
const double runTileDimmed = 0.38;

/// FT-128 (MA5) : une vignette de la grille En cours apparaît quand son
/// image arrive (d'un tireté ou de la carte en cours à l'image) : 200 ms,
/// opacité 0 → 1 et échelle 0,94 → 1. P1 : une vignette grisée qui devient
/// prête passe de 0,38 à 1, sans échelle. Moins de mouvement : fondu de
/// 100 ms sans échelle. Au montage : rien (premier affichage, retour sur
/// l'écran). Les vignettes dont l'image arrive dans le même état partent à
/// la même image, sans file d'attente.
class RunTileMotion extends StatefulWidget {
  const RunTileMotion({
    super.key,
    required this.index,
    required this.look,
    required this.child,
  });

  final int index;
  final RunTileLook look;
  final Widget child;

  @override
  State<RunTileMotion> createState() => _RunTileMotionState();
}

class _RunTileMotionState extends State<RunTileMotion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = ForgeMotion.controller(
    vsync: this,
    duration: ForgeMotion.runTile,
    value: 1,
  );
  double _fromOpacity = 1;
  double _fromScale = 1;

  static bool _shown(RunTileLook look) =>
      look == RunTileLook.image || look == RunTileLook.dimmed;

  @override
  void didUpdateWidget(RunTileMotion old) {
    super.didUpdateWidget(old);
    final from = old.look;
    final to = widget.look;
    final reduced = ForgeMotion.reducedOf(context);
    if (!_shown(from) && _shown(to)) {
      // L'image arrive.
      _fromOpacity = 0;
      _fromScale = reduced ? 1 : ForgeMotion.runTileScaleFrom;
    } else if (from == RunTileLook.dimmed &&
        to == RunTileLook.image &&
        !_controller.isAnimating) {
      // P1 : l'image est déjà là, elle s'éclaircit (l'atténuation de la
      // vignette passe ici, sous la même opacité).
      _fromOpacity = runTileDimmed;
      _fromScale = 1;
    } else {
      return;
    }
    _controller.duration = ForgeMotion.pick(
      ForgeMotion.runTile,
      reduced: reduced,
    );
    _controller.value = 0;
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) {
      final k = ForgeMotion.curve.transform(_controller.value);
      return Opacity(
        key: RunningMotionKeys.tileFade(widget.index),
        opacity: _fromOpacity + (1 - _fromOpacity) * k,
        child: Transform.scale(
          key: RunningMotionKeys.tileScale(widget.index),
          scale: _fromScale + (1 - _fromScale) * k,
          child: child,
        ),
      );
    },
    child: widget.child,
  );
}

/// FT-128 (MA5, P2) : la barre de l'étape active. Au sein d'une étape, elle
/// glisse vers chaque nouvelle valeur (200 ms, courbe commune) ; au
/// changement d'étape, quand la fraction recule (remise à 0, étape
/// suivante) ou devient nulle : sans transition ; indéterminée : inchangée.
/// Même chose en « moins de mouvement » : c'est une information (contrôleur
/// à durée réelle, R1).
class RunProgressBar extends StatefulWidget {
  const RunProgressBar({
    super.key,
    required this.barKey,
    required this.fraction,
    required this.step,
    this.minHeight = 6,
  });

  /// Clé de la `LinearProgressIndicator`.
  final Key barKey;
  final double? fraction;

  /// L'étape active : un changement d'étape ne glisse pas.
  final Object? step;
  final double minHeight;

  @override
  State<RunProgressBar> createState() => _RunProgressBarState();
}

class _RunProgressBarState extends State<RunProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = ForgeMotion.controller(
    vsync: this,
    duration: ForgeMotion.runTile,
    value: 1,
  );
  late double? _from = widget.fraction;
  late double? _to = widget.fraction;

  double? get _now {
    final from = _from, to = _to;
    if (from == null || to == null) return to;
    return from + (to - from) * ForgeMotion.curve.transform(_controller.value);
  }

  @override
  void didUpdateWidget(RunProgressBar old) {
    super.didUpdateWidget(old);
    final next = widget.fraction;
    final sameStep = widget.step == old.step;
    if (next == _to && sameStep) return;
    final now = _now;
    final to = _to;
    final glide =
        sameStep &&
        now != null &&
        to != null &&
        next != null &&
        next > 0 &&
        next >= to;
    _to = next;
    if (!glide) {
      _controller.stop();
      _from = next;
      _controller.value = 1;
      return;
    }
    _from = now;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) => LinearProgressIndicator(
      key: widget.barKey,
      value: _now,
      minHeight: widget.minHeight,
    ),
  );
}
