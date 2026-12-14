import 'package:flutter/widgets.dart';

import '../cubit/forge_state.dart' show CopyRef;
import '../forge_keys.dart';
import '../theme/forge_motion.dart';

/// FT-128 (MA4) : d'un exemplaire à l'autre de la même carte, la bande
/// d'arts glisse de 14 px dans le sens de la navigation (l'exemplaire
/// suivant arrive par la droite) et passe de 0,3 à 1 d'opacité, en 250 ms.
/// Moins de mouvement : le fondu seul, en 100 ms. À l'ouverture et d'une
/// carte à l'autre : rien.
class CopyShift extends StatefulWidget {
  const CopyShift({super.key, required this.copy, required this.child});

  final CopyRef? copy;
  final Widget child;

  @override
  State<CopyShift> createState() => _CopyShiftState();
}

class _CopyShiftState extends State<CopyShift>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = ForgeMotion.controller(
    vsync: this,
    duration: ForgeMotion.strip,
    value: 1,
  );
  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    curve: ForgeMotion.curve,
  );
  int _direction = 0;
  bool _reduced = false;

  @override
  void didUpdateWidget(CopyShift old) {
    super.didUpdateWidget(old);
    final from = old.copy;
    final to = widget.copy;
    if (from == null || to == null) return;
    if (from.groupId != to.groupId || from.index == to.index) return;
    _direction = to.index > from.index ? 1 : -1;
    _reduced = ForgeMotion.reducedOf(context);
    _controller.duration = ForgeMotion.pick(
      ForgeMotion.strip,
      reduced: _reduced,
    );
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _progress,
    builder: (context, child) {
      final v = _progress.value;
      const from = ForgeMotion.stripOpacityFrom;
      return Opacity(
        key: ForgeKeys.stripFade,
        opacity: from + (1 - from) * v,
        child: Transform.translate(
          key: ForgeKeys.stripSlide,
          offset: Offset(
            _reduced ? 0 : _direction * ForgeMotion.stripOffset * (1 - v),
            0,
          ),
          child: child,
        ),
      );
    },
    child: widget.child,
  );
}
