import 'package:flutter/widgets.dart';

import '../cubit/forge_state.dart';

/// FT-128 (MA13) : changement d'étape. Squelette (P3) : l'API seule, sans
/// animation.
class PhaseMotion extends StatefulWidget {
  const PhaseMotion({super.key, required this.phase, required this.child});

  final ForgePhase phase;
  final Widget child;

  /// L'opacité d'un écran (sortant ou entrant).
  static const Key fadeKey = Key('forge.phase.fade');

  /// Le glissement de la partie qui bouge d'un écran.
  static const Key slideKey = Key('forge.phase.slide');

  @override
  State<PhaseMotion> createState() => _PhaseMotionState();
}

class _PhaseMotionState extends State<PhaseMotion> {
  @override
  Widget build(BuildContext context) => widget.child;
}

/// Un écran dans [PhaseMotion] : [exiting] pour celui qui sort.
class PhaseLayer extends StatelessWidget {
  const PhaseLayer({super.key, required this.exiting, required this.child});

  final bool exiting;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// La partie d'un écran qui glisse (le corps) ; la barre et le pied restent
/// en place.
class PhaseSlide extends StatelessWidget {
  const PhaseSlide({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}
