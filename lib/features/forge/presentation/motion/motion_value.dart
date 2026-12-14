import 'package:flutter/widgets.dart';

import '../theme/forge_motion.dart';

/// FT-128 : un nombre qui glisse vers sa nouvelle valeur ([duration], courbe
/// commune), sur un contrôleur à durée réelle (R1). Un changement pendant
/// le glissement repart de la valeur affichée, sans saut ni file d'attente.
/// [Duration.zero] : la valeur saute (moins de mouvement, premier
/// affichage).
class MotionValue extends StatefulWidget {
  const MotionValue({
    super.key,
    required this.value,
    required this.duration,
    required this.builder,
    this.curve = ForgeMotion.curve,
    this.child,
  });

  final double value;
  final Duration duration;
  final Curve curve;
  final Widget Function(BuildContext context, double value, Widget? child)
  builder;
  final Widget? child;

  @override
  State<MotionValue> createState() => _MotionValueState();
}

class _MotionValueState extends State<MotionValue>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = ForgeMotion.controller(
    vsync: this,
    duration: const Duration(milliseconds: 1),
    value: 1,
  );
  late double _from = widget.value;
  late double _to = widget.value;

  double get _now =>
      _from + (_to - _from) * widget.curve.transform(_controller.value);

  @override
  void didUpdateWidget(MotionValue old) {
    super.didUpdateWidget(old);
    if (widget.value == _to) return;
    final now = _now;
    _to = widget.value;
    if (widget.duration == Duration.zero) {
      _controller.stop();
      _from = _to;
      _controller.value = 1;
      return;
    }
    _from = now;
    _controller.duration = widget.duration;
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
    builder: (context, child) => widget.builder(context, _now, child),
    child: widget.child,
  );
}

/// FT-128 : un contenu qui apparaît en fondu à son montage ([duration],
/// courbe commune), sur un contrôleur à durée réelle.
class FadeInOnMount extends StatefulWidget {
  const FadeInOnMount({super.key, required this.duration, required this.child});

  final Duration duration;
  final Widget child;

  @override
  State<FadeInOnMount> createState() => _FadeInOnMountState();
}

class _FadeInOnMountState extends State<FadeInOnMount>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = ForgeMotion.controller(
    vsync: this,
    duration: widget.duration,
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: ForgeMotion.curve,
  );

  @override
  void initState() {
    super.initState();
    if (widget.duration == Duration.zero) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _opacity,
    // Actif dès la première image (aucune animation ne retarde une
    // action) : lisible aussi par l'accessibilité pendant le fondu.
    alwaysIncludeSemantics: true,
    child: widget.child,
  );
}
