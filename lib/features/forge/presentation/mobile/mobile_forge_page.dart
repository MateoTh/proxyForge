import 'package:flutter/material.dart';

import '../theme/forge_colors.dart';
import '../widgets/brand.dart';

/// Shell technique de la racine mobile (EN-001 AC-5) : barre de marque et
/// rien d'autre. Aucune copy produit — les écrans arrivent avec FT-044 →
/// FT-048, chacun sur sa maquette (`refs/mobile/`).
class MobileForgePage extends StatelessWidget {
  const MobileForgePage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      body: const SafeArea(child: Column(children: [BrandBar()])),
    );
  }
}
