import 'package:flutter/widgets.dart';

/// FT-086 : largeur sous laquelle le web monte les écrans mobiles.
const double webNarrowBreakpoint = 720;

/// FT-086 AC-1 : accueil du web — [narrow] sous [breakpoint] de large,
/// [wide] au-delà. Réévalué à chaque redimensionnement ; l'état métier vit
/// dans le `ForgeCubit` commun, pas ici.
class WebLayoutSwitch extends StatelessWidget {
  const WebLayoutSwitch({
    super.key,
    required this.wide,
    required this.narrow,
    this.breakpoint = webNarrowBreakpoint,
  });

  final Widget wide;
  final Widget narrow;
  final double breakpoint;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) =>
        constraints.maxWidth < breakpoint ? narrow : wide,
  );
}
