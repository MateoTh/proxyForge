import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../forge_keys.dart';
import '../theme/forge_motion.dart';

/// FT-128 (MA8) : le bandeau « Annuler » monte de 80 px en apparaissant
/// (200 ms) et redescend en s'effaçant (200 ms), figé et sans pointeur
/// pendant sa sortie, puis quitte l'arbre. Il est actif dès la première
/// image, là où il est dessiné. Moins de mouvement : fondu de 100 ms, sans
/// monter. [toast] porte son propre centrage : `ToastPresence` est l'enfant
/// direct du `Positioned`.
class ToastPresence extends StatefulWidget {
  const ToastPresence({super.key, required this.toast});

  /// `null` : pas de bandeau.
  final Widget? toast;

  /// La course de la maquette (page 16, MA8).
  static const double rise = 80;

  @override
  State<ToastPresence> createState() => _ToastPresenceState();
}

class _ToastPresenceState extends State<ToastPresence>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = ForgeMotion.controller(
    vsync: this,
    duration: ForgeMotion.toast,
  );
  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    curve: ForgeMotion.curve,
    reverseCurve: ForgeMotion.curve.flipped,
  );

  /// Le bandeau montré : le dernier construit, gardé pendant la sortie.
  late Widget? _shown = widget.toast;
  bool _closing = false;
  bool _reduced = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      // Sorti (valeur 0, sans attendre l'image d'après) : hors de l'arbre.
      if (_controller.value == 0 && _closing) {
        setState(() {
          _closing = false;
          _shown = null;
        });
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = ForgeMotion.reducedOf(context);
    if (_started) return;
    _started = true;
    // Un bandeau dès le montage : il vient d'une action, il monte.
    if (_shown != null) _enter();
  }

  void _enter() {
    _controller.duration = ForgeMotion.pick(
      ForgeMotion.toast,
      reduced: _reduced,
    );
    _controller.forward();
  }

  @override
  void didUpdateWidget(ToastPresence old) {
    super.didUpdateWidget(old);
    final toast = widget.toast;
    if (toast != null) {
      _shown = toast;
      if (old.toast != null && !_closing) return;
      _closing = false;
      _enter();
      return;
    }
    if (old.toast == null || _closing) return;
    _closing = true;
    _controller.reverseDuration = ForgeMotion.pick(
      ForgeMotion.toast,
      reduced: _reduced,
    );
    _controller.reverse();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    if (shown == null) return const SizedBox.shrink();
    // Le déplacement est juste sous la boîte qui accepte le clic hors de ses
    // bords : rien entre les deux ne refuse un clic sur le bandeau dessiné.
    return _HitWhereDrawn(
      child: AnimatedBuilder(
        animation: _progress,
        builder: (context, child) => Transform.translate(
          key: ForgeKeys.toastSlide,
          offset: Offset(
            0,
            _reduced ? 0 : ToastPresence.rise * (1 - _progress.value),
          ),
          child: child,
        ),
        child: IgnorePointer(
          ignoring: _closing,
          child: FadeTransition(
            key: ForgeKeys.toastFade,
            opacity: _progress,
            // Lisible et actif dès la première image (aucune animation ne
            // retarde une action).
            alwaysIncludeSemantics: true,
            child: shown,
          ),
        ),
      ),
    );
  }
}

/// Le bandeau prend le clic là où il est dessiné, même pendant sa montée,
/// quand il est encore hors de sa boîte (aucune animation ne retarde une
/// action). À poser directement dans le `Positioned` qui le place.
class _HitWhereDrawn extends SingleChildRenderObjectWidget {
  const _HitWhereDrawn({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderHitWhereDrawn();
}

class _RenderHitWhereDrawn extends RenderProxyBox {
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!hitTestChildren(result, position: position)) return false;
    result.add(BoxHitTestEntry(this, position));
    return true;
  }
}
