import 'package:flutter/material.dart';

import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';

/// Ligne de message à icône (FT-092, `refs/maquette`, page 2, R2 et X1) :
/// icône alerte 16 de la couleur de l'état, texte 14.
///
/// Par défaut, une ligne de 20 : [lead], puis [detail] en mono 12 `fg3`
/// (coupé par des points de suspension : c'est une donnée de l'utilisateur),
/// ou un lien [action]. [InlineNotice.block] : un texte libre sur plusieurs
/// lignes.
class InlineNotice extends StatelessWidget {
  const InlineNotice({
    super.key,
    required this.color,
    required String this.lead,
    this.detail,
    this.action,
    this.onAction,
  }) : body = null;

  const InlineNotice.block({
    super.key,
    required this.color,
    required InlineSpan this.body,
  }) : lead = null,
       detail = null,
       action = null,
       onAction = null;

  /// Couleur de l'icône : `wa` (à vérifier) ou `er` (bloquant).
  final Color color;
  final String? lead;
  final String? detail;
  final String? action;
  final VoidCallback? onAction;
  final InlineSpan? body;

  static const double lineHeight = 20;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final text = ForgeText.ui(
      ForgeSize.body,
      color: c.fg1,
      height: ForgeSize.lineHeight,
    );
    final icon = Icon(ForgeIcons.alert, size: 16, color: color);

    if (body case final body?) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Padding(padding: const EdgeInsets.only(top: 2), child: icon),
          Expanded(child: Text.rich(body, style: text)),
        ],
      );
    }

    if (action case final action?) {
      // Rien n'est coupé (charte, règle 7) : faute de place, la ligne
      // rétrécit.
      return SizedBox(
        height: lineHeight,
        child: Align(
          alignment: Alignment.centerLeft,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              height: lineHeight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  icon,
                  Text(lead!, style: text, maxLines: 1),
                  Text('·', style: text.copyWith(color: c.fg3)),
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: onAction,
                      child: Text(
                        action,
                        maxLines: 1,
                        style: text.copyWith(
                          decoration: TextDecoration.underline,
                          decorationColor: c.fg1,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: lineHeight,
      child: Row(
        spacing: 8,
        children: [
          icon,
          Text(lead!, style: text, maxLines: 1),
          if (detail case final detail?)
            Flexible(
              child: Text(
                detail,
                style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  }
}
