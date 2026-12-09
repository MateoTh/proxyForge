import 'package:flutter/material.dart';

import '../../../../forge/presentation/theme/forge_colors.dart';
import '../../../../forge/presentation/theme/forge_text.dart';

/// Entrée de l'Accueil (FT-101, `refs/maquette` page 6, MB1) : fond `sf`,
/// filet `bd`, rayon 0, marges 18 / 14 / 18 / 16, `spacing` 14 : icône 22
/// `fg3` (sans pastille), titre `title` gras, sous-titre `body` `fg3`,
/// chevron `fg3`. [footer] se place sous le sous-titre, dans le texte.
/// Appuyée : fond `hl`.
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

  /// Clé de la zone tactile.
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
          border: Border.all(color: c.bd),
        ),
        child: InkWell(
          key: widget.rowKey,
          onTap: widget.onTap,
          onHighlightChanged: (v) => setState(() => _pressed = v),
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 14, 18),
            child: Row(
              spacing: 14,
              children: [
                Icon(widget.icon, size: 22, color: c.fg3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        widget.title,
                        style: ForgeText.ui(
                          ForgeSize.title,
                          color: c.fg1,
                          weight: FontWeight.w700,
                        ).copyWith(letterSpacing: -0.01 * ForgeSize.title),
                      ),
                      Text(
                        widget.subtitle,
                        style: ForgeText.ui(ForgeSize.body, color: c.fg3),
                      ),
                      if (footer != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: footer,
                        ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, size: 20, color: c.fg3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
