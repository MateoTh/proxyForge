import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../cubit/forge_state.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../mobile_formats.dart';
import '../mobile_keys.dart';
import '../widgets/mobile_buttons.dart';
import '../widgets/mobile_decklist_field.dart';
import '../widgets/mobile_error_card.dart';
import '../widgets/mobile_footer.dart';
import '../widgets/mobile_rows.dart';
import '../widgets/mobile_top_bar.dart';

/// Repos et Erreur bloquante (maquette rangées 1 et 6) : en-tête Decklist +
/// Coller, champ, puis soit les lignes de réglage et la note upscale, soit
/// la carte d'erreur ; pied « Forger ».
class MobileHomeScreen extends StatefulWidget {
  const MobileHomeScreen({
    super.key,
    required this.state,
    required this.onText,
    required this.onForge,
    required this.onSettings,
    required this.onRetry,
    required this.onTokens,
    required this.onPreview,
    this.onHome,
  });

  final ForgeState state;
  final ValueChanged<String> onText;

  /// Forger : ouvre l'Aperçu (FT-044, flux mobile).
  final VoidCallback onForge;
  final VoidCallback onSettings;

  /// « Réessayer » de la carte d'erreur.
  final VoidCallback onRetry;

  /// Ligne « Jetons » (FT-048) : ouvre l'Aperçu sur le sous-écran Jetons.
  final VoidCallback onTokens;

  /// « Visualiser les cartes » (FT-049) : ouvre l'Aperçu.
  final VoidCallback onPreview;

  /// FT-070 : retour vers l'Accueil (chevron + « Proxies d'un deck ») ;
  /// `null` : barre marque + « proxyforge ».
  final VoidCallback? onHome;

  @override
  State<MobileHomeScreen> createState() => _MobileHomeScreenState();
}

class _MobileHomeScreenState extends State<MobileHomeScreen> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  /// « Coller » : le presse-papiers texte remplace la decklist ; vide → rien.
  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null || text.trim().isEmpty || !mounted) return;
    widget.onText(text);
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final state = widget.state;
    final failure = state.failure;
    final failed = state.phase == ForgePhase.failed && failure != null;
    return Column(
      children: [
        MobileTopBar(
          onSettings: widget.onSettings,
          onBack: widget.onHome,
          title: deckFlowTitle,
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  spacing: 12,
                  children: [
                    Text(
                      decklistSectionLabel,
                      style: ForgeText.ui(
                        13,
                        color: c.fg3,
                        weight: FontWeight.w600,
                      ).copyWith(letterSpacing: 0.05 * 13),
                    ),
                    MobileChipButton(
                      key: MobileKeys.pasteButton,
                      label: pasteLabel,
                      icon: Icons.content_paste_outlined,
                      onPressed: _paste,
                    ),
                  ],
                ),
                MobileDecklistField(
                  key: MobileKeys.decklistField,
                  text: state.input.text ?? '',
                  focusNode: _focus,
                  onChanged: widget.onText,
                ),
                if (failed)
                  MobileErrorCard(
                    failure: failure,
                    onRetry: widget.onRetry,
                    onEdit: _focus.requestFocus,
                  )
                else ...[
                  MobileRowGroup(
                    children: [
                      MobileNavRow(
                        key: MobileKeys.rowOutput,
                        icon: ForgeIcons.fileText,
                        label: rowOutputLabel,
                        value: outputRowValue(state.settings),
                        onTap: widget.onSettings,
                      ),
                      MobileNavRow(
                        key: MobileKeys.rowBack,
                        icon: ForgeIcons.dfc,
                        label: rowBackLabel,
                        value: backRowValue(state.settings.print),
                        onTap: widget.onSettings,
                      ),
                      // FT-048 : ouvre l'Aperçu sur les jetons (il faut une
                      // decklist, comme pour Forger).
                      MobileNavRow(
                        key: MobileKeys.rowTokens,
                        icon: ForgeIcons.card,
                        label: rowTokensLabel,
                        value: tokensRowValueFor(state.input.text),
                        onTap: state.canForge ? widget.onTokens : null,
                      ),
                    ],
                  ),
                  _UpscaleNote(),
                ],
              ],
            ),
          ),
        ),
        // FT-049 : « Visualiser les cartes » (secondaire) au-dessus de
        // « Forger » (primaire), qui lance la forge comme sur desktop.
        MobileFooter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              MobileSecondaryButton(
                key: MobileKeys.previewCardsButton,
                label: visualizeCardsLabel,
                icon: ForgeIcons.grid,
                radius: 12,
                onPressed: state.canForge ? widget.onPreview : null,
              ),
              MobilePrimaryButton(
                key: MobileKeys.forgeButton,
                label: forgeLabel,
                icon: ForgeIcons.hammer,
                onPressed: state.canForge ? widget.onForge : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// « Impression en 745×1040 — l'upscale ×2 à ×4 se fait sur proxyforge
/// Desktop. » : 13 `fg3`, taille en mono 12.5, icône info 16 `fg4`.
class _UpscaleNote extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(ForgeIcons.info, size: 16, color: c.fg4),
        ),
        Expanded(
          child: Text.rich(
            TextSpan(
              style: ForgeText.ui(13, color: c.fg3, height: 1.45),
              children: [
                const TextSpan(text: mobileUpscaleNoteLead),
                TextSpan(
                  text: mobileUpscaleNoteSize,
                  style: ForgeText.mono(12.5, color: c.fg3, height: 1.45),
                ),
                const TextSpan(text: mobileUpscaleNoteTail),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
