import '../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';

/// Loupe ⤢ de la tuile et de la bande (FT-084, maquette H) : 28 × 28,
/// carré, icône 14. Repos `sf` / `bd` / `fg1`, sans ombre (FT-091) ;
/// survol à l'encre `fg1`, icône `bg` ; pressé : ombre interne, échelle 0,94.
/// Sans infobulle ; hors de l'ordre de tabulation.
class ZoomButton extends StatefulWidget {
  const ZoomButton({
    super.key,
    required this.onPressed,
    this.semanticLabel,
    this.touch = false,
  });

  /// Téléphone (FT-138) : le même bouton, au coin d'une zone de 44.
  final bool touch;

  final VoidCallback onPressed;

  /// `null` : « Agrandir », dans la langue affichée.
  final String? semanticLabel;

  @override
  State<ZoomButton> createState() => _ZoomButtonState();
}

class _ZoomButtonState extends State<ZoomButton> {
  bool _hover = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final active = _hover || _pressed;
    return Semantics(
      // Un nœud à part : la tuile autour a sa propre action.
      container: true,
      button: true,
      onTap: widget.onPressed,
      label: widget.semanticLabel ?? AppStrings.of(context).zoomSemanticLabel,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapCancel: () => setState(() => _pressed = false),
          onTapUp: (_) => setState(() => _pressed = false),
          onTap: widget.onPressed,
          child: _zone(
            AnimatedScale(
              scale: _pressed ? .94 : 1,
              duration: const Duration(milliseconds: 80),
              child: Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active ? c.fg1 : c.sf,
                  border: Border.all(color: active ? c.fg1 : c.bd),
                ),
                // Ombre interne `inset 0 1 3 rgba(0,0,0,.35)`, peinte par-dessus
                // le fond (une ombre de `decoration` passerait dessous).
                foregroundDecoration: _pressed
                    ? const BoxDecoration(
                        boxShadow: [
                          BoxShadow(
                            // FT-091 : voile noir à 35 % posé sur le bouton,
                            // au-dessus de l'image (liste B), pas un token.
                            color: Color(0x59000000),
                            blurRadius: 3,
                            offset: Offset(0, 1),
                            blurStyle: BlurStyle.inner,
                          ),
                        ],
                      )
                    : null,
                child: Icon(
                  ForgeIcons.max,
                  size: 14,
                  color: active ? c.bg : c.fg1,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _zone(Widget button) => widget.touch
      ? Container(
          width: 44,
          height: 44,
          padding: const EdgeInsets.all(3),
          alignment: Alignment.bottomRight,
          child: button,
        )
      : button;
}
