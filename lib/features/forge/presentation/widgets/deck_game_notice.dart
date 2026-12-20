import '../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

import '../../domain/game/deck_detection.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import '../web/web_home_view.dart' show WebLink;
import 'forge_buttons.dart';
import 'game_scope.dart';

/// FT-114 AC-7 (maquette § 3) : bandeau de la carte Decklist quand la liste
/// est d'un autre jeu, entre le champ et le pied. K5 : bord et icône
/// d'avertissement, « Revenir à … » et « Vider le champ ». K6 : bord gris,
/// « Passer à … ». Rien quand la liste convient.
class DeckGameNotice extends StatelessWidget {
  const DeckGameNotice({super.key, required this.text, required this.onClear});

  final String text;
  final VoidCallback onClear;

  static const Key noticeKey = Key('forge.deckGameNotice');

  @override
  Widget build(BuildContext context) {
    final scope = GameScope.maybeOf(context);
    final detection = scope?.detect(text) ?? const DeckFits();
    final select = scope?.onSelect;
    if (scope == null || select == null) return const SizedBox.shrink();
    final c = ForgeColors.of(context);
    final (
      IconData icon,
      Color tone,
      String line,
      List<Widget> actions,
    ) = switch (detection) {
      DeckFits() => (ForgeIcons.info, c.fg2, '', const <Widget>[]),
      DeckOfOtherGame(:final game) => (
        ForgeIcons.alert,
        c.wa,
        AppStrings.of(context).wrongGameLine(scope.game, game),
        [
          ForgeSecondaryButton(
            label: AppStrings.of(context).backToGameLabel(game),
            onPressed: () => select(game),
          ),
          WebLink(
            label: AppStrings.of(context).clearFieldLabel,
            onPressed: onClear,
          ),
        ],
      ),
      DeckSuggestsGame(:final game) => (
        ForgeIcons.undo,
        c.fg2,
        AppStrings.of(context).otherGameLine(game),
        [
          ForgeSecondaryButton(
            label: AppStrings.of(context).switchToGameLabel(game),
            onPressed: () => select(game),
          ),
        ],
      ),
    };
    if (detection is DeckFits) return const SizedBox.shrink();
    final message = Row(
      spacing: 10,
      children: [
        Icon(icon, size: 16, color: tone),
        Expanded(
          child: Text(line, style: ForgeText.ui(ForgeSize.body, color: c.fg1)),
        ),
      ],
    );
    return Container(
      key: noticeKey,
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: c.bd),
          left: BorderSide(color: tone, width: 3),
        ),
      ),
      // Étroit (téléphone) : les boutons passent sous le message.
      child: LayoutBuilder(
        builder: (context, box) => box.maxWidth < 520
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 6,
                children: [
                  message,
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 10,
                    children: actions,
                  ),
                ],
              )
            : Row(
                spacing: 10,
                children: [
                  Expanded(child: message),
                  ...actions,
                ],
              ),
      ),
    );
  }
}
