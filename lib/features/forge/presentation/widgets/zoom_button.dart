import 'package:flutter/material.dart';

import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';

/// Loupe ⤢ de la tuile et de la bande (FT-084, maquette H) : 28 × 28,
/// radius 6, icône 14. Repos `sf` / `hl` / `fg1` avec ombre légère ;
/// survol `pr`, icône blanche ; pressé : ombre interne, échelle 0,94.
/// Sans infobulle ; hors de l'ordre de tabulation.
class ZoomButton extends StatefulWidget {
  const ZoomButton({
    super.key,
    required this.onPressed,
    this.semanticLabel = zoomSemanticLabel,
  });

  final VoidCallback onPressed;
  final String semanticLabel;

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
      button: true,
      label: widget.semanticLabel,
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
          child: AnimatedScale(
            scale: _pressed ? .94 : 1,
            duration: const Duration(milliseconds: 80),
            child: Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: active ? c.pr : c.sf,
                border: Border.all(color: active ? c.pr : c.hl),
                borderRadius: BorderRadius.circular(6),
                boxShadow: [
                  if (!_pressed)
                    BoxShadow(
                      color: Color(_hover ? 0x40191E25 : 0x2E191E25),
                      blurRadius: _hover ? 6 : 3,
                      offset: Offset(0, _hover ? 2 : 1),
                    ),
                ],
              ),
              // Ombre interne `inset 0 1 3 rgba(0,0,0,.35)`, peinte par-dessus
              // le fond (une ombre de `decoration` passerait dessous).
              foregroundDecoration: _pressed
                  ? BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: const [
                        BoxShadow(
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
                color: active ? Colors.white : c.fg1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
