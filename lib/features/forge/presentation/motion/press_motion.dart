import 'package:flutter/widgets.dart';

import '../theme/forge_motion.dart';

/// FT-128 (MA12) : clés de test du bouton principal qui s'enfonce.
abstract final class PressMotionKeys {
  /// Le `Transform` de l'enfoncement (échelle 1 → 0,96).
  static const scale = Key('pressMotion.scale');
}

/// FT-128 (MA12) : le bouton principal s'enfonce au clic, « comme un coup
/// porté ». À l'appui (souris ou doigt) : échelle 1 → 0,96 en 80 ms ; au
/// relâchement ou à l'annulation : retour à 1 en 200 ms, courbe commune
/// (amortie, sans dépassement). Moins de mouvement : pas d'échelle, le
/// bouton s'éclaircit le temps de l'appui, en fondu de 100 ms aller et
/// retour ([builder] reçoit la part d'éclaircissement, 0 → 1).
///
/// - Le clic n'est jamais retardé : l'appui est lu par un [Listener], hors
///   de l'arène des gestes ; le bouton reçoit ses événements comme avant et
///   déclenche `onPressed` au relâchement.
/// - Aucune taille ne change : `Transform.scale`, la mise en page reste
///   celle du bouton au repos.
/// - Appui très court : l'enfoncement (ou l'éclaircissement) va jusqu'au
///   bout avant de revenir, pour rester visible même si le relâchement
///   arrive avant 80 ms.
/// - Nouvel appui pendant le retour : repart de la valeur affichée.
/// - Désactivé ([enabled] faux) : rien.
class PressMotion extends StatefulWidget {
  const PressMotion({super.key, required this.enabled, required this.builder});

  /// Part de `paper` mêlée au fond du bouton quand il s'éclaircit (moins de
  /// mouvement) : un voile clair pris dans la palette, sans couleur
  /// littérale hors de `theme/`.
  static const double lightness = 0.2;

  /// [base] éclairci vers [veil] selon [light] (0 → 1) ; [base] tel quel au
  /// repos.
  static Color lighten(Color base, Color veil, double light) =>
      light <= 0 ? base : Color.lerp(base, veil, lightness * light)!;

  final bool enabled;
  final Widget Function(BuildContext context, double light) builder;

  @override
  State<PressMotion> createState() => _PressMotionState();
}

class _PressMotionState extends State<PressMotion>
    with SingleTickerProviderStateMixin {
  /// La profondeur de l'appui : 0 au repos, 1 enfoncé (ou éclairci).
  late final AnimationController _depth = ForgeMotion.controller(
    vsync: this,
    duration: ForgeMotion.buttonDown,
  )..addListener(_onTick);

  /// Pointeurs posés sur le bouton.
  final Set<int> _pointers = {};

  /// « Moins de mouvement » lu au dernier build, figé à l'appui pour tout
  /// l'aller-retour.
  bool _reducedNow = false;
  bool _reduced = false;

  bool get _held => _pointers.isNotEmpty;

  void _down(PointerDownEvent event) {
    if (!widget.enabled) return;
    _pointers.add(event.pointer);
    if (_pointers.length > 1) return;
    _reduced = _reducedNow;
    _depth.animateTo(
      1,
      duration: _reduced ? ForgeMotion.reduced : ForgeMotion.buttonDown,
      curve: ForgeMotion.curve,
    );
  }

  void _release(PointerEvent event) {
    if (!_pointers.remove(event.pointer) || _held) return;
    // Appui très court : l'aller se termine d'abord ([_onTick]).
    if (_depth.status == AnimationStatus.forward) return;
    _back();
  }

  /// Appui très court : le retour part à l'image où l'aller atteint 1 (le
  /// statut « terminé » n'arriverait qu'à l'image suivante).
  void _onTick() {
    if (_depth.value >= 1 &&
        !_held &&
        _depth.status == AnimationStatus.forward) {
      _back();
    }
  }

  void _back() => _depth.animateBack(
    0,
    duration: _reduced ? ForgeMotion.reduced : ForgeMotion.buttonUp,
    curve: ForgeMotion.curve,
  );

  @override
  void didUpdateWidget(PressMotion old) {
    super.didUpdateWidget(old);
    if (!widget.enabled && old.enabled) {
      // Désactivé pendant l'appui : retour au repos, sans animation.
      _pointers.clear();
      _depth.stop();
      _depth.value = 0;
    }
  }

  @override
  void dispose() {
    _depth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _reducedNow = ForgeMotion.reducedOf(context);
    return Listener(
      onPointerDown: _down,
      onPointerUp: _release,
      onPointerCancel: _release,
      child: AnimatedBuilder(
        animation: _depth,
        builder: (context, _) {
          final depth = _depth.value;
          return Transform.scale(
            key: PressMotionKeys.scale,
            scale: _reduced ? 1 : 1 - (1 - ForgeMotion.buttonScale) * depth,
            child: widget.builder(context, _reduced ? depth : 0),
          );
        },
      ),
    );
  }
}
