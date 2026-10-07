import 'package:flutter/material.dart';

import '../../../../forge/presentation/theme/forge_colors.dart';
import '../../../../forge/presentation/theme/forge_text.dart';

/// Entrée de l'Accueil (FT-070, maquette rangées 1 et 10) : carte bordure
/// `hl` radius 12 fond `sf` ; ligne `min-height 88`, `padding 16 10 16 16`,
/// `gap 14` : pastille 44 `prbg` / icône 22 `prt`, titre 17/600, sous-titre
/// 13.5 `fg3`, chevron `fg4`. Appuyée : fond `hl`, bordure `bd`. [footer]
/// s'ajoute sous la ligne, dans la même bordure.
class MobileHomeEntry extends StatefulWidget {
  const MobileHomeEntry({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.rowKey,
    this.footer,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  /// Clé de la ligne tactile seule (sans [footer]).
  final Key? rowKey;
  final Widget? footer;

  @override
  State<MobileHomeEntry> createState() => _MobileHomeEntryState();
}

class _MobileHomeEntryState extends State<MobileHomeEntry> {
  var _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final footer = widget.footer;
    return Material(
      type: MaterialType.transparency,
      child: Ink(
        decoration: BoxDecoration(
          color: _pressed ? c.hl : c.sf,
          border: Border.all(color: _pressed ? c.bd : c.hl),
          borderRadius: BorderRadius.circular(12),
        ),
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: (v) => setState(() => _pressed = v),
          borderRadius: BorderRadius.circular(12),
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          child: Column(
            children: [
              ConstrainedBox(
                key: widget.rowKey,
                constraints: const BoxConstraints(minHeight: 88),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 10, 16),
                  child: Row(
                    spacing: 14,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: c.prbg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(widget.icon, size: 22, color: c.prt),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 3,
                          children: [
                            Text(
                              widget.title,
                              style: ForgeText.ui(
                                17,
                                color: c.fg1,
                                weight: FontWeight.w600,
                              ).copyWith(letterSpacing: -0.01 * 17),
                            ),
                            Text(
                              widget.subtitle,
                              style: ForgeText.ui(13.5, color: c.fg3),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right, size: 20, color: c.fg4),
                    ],
                  ),
                ),
              ),
              ?footer,
            ],
          ),
        ),
      ),
    );
  }
}
