import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/decklist_parser.dart';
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
import '../../web/web_card_tile.dart';
import '../../web/web_formats.dart';
import '../../web/web_hero.dart';
import '../../web/web_how_sheet.dart';
import '../../web/web_mention.dart';
import '../../web/web_your_cards.dart';
import '../../widgets/card_tile.dart';
import '../../widgets/forge_buttons.dart';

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
    this.isWeb = false,
    this.thumbnailImage,
  }) : assert(!isWeb || thumbnailImage != null);

  /// FT-089 : dans un navigateur étroit — décor, accroche, exemple,
  /// « Comment ça marche », vignettes, mention ; sans note upscale.
  final bool isWeb;

  /// Images du décor et des vignettes (web).
  final ThumbnailImage? thumbnailImage;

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

  static const _parser = DecklistParser();

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final state = widget.state;
    final failure = state.failure;
    final failed = state.phase == ForgePhase.failed && failure != null;
    final web = widget.isWeb;
    final text = state.input.text ?? '';
    final filled = state.hasDecklist;
    final welcome = web && !filled && !failed;
    final example = web && text == webExampleDecklist;
    final parsed = web ? _parser.parse(text) : null;
    final recognized = parsed != null && parsed.entries.isNotEmpty;
    // FT-089 : sur le web, Aperçu et Forger demandent une carte reconnue.
    final canGo = state.canForge && (!web || recognized);
    final thumbs = widget.thumbnailImage;

    final content = Column(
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
                if (welcome) const _WebHeroText(),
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
                if (example) _WebExampleStrip(onClear: () => widget.onText('')),
                MobileDecklistField(
                  key: MobileKeys.decklistField,
                  text: text,
                  focusNode: _focus,
                  onChanged: widget.onText,
                  height: !web ? 210 : (!filled || example ? 150 : 190),
                  highlighted: web && filled,
                ),
                if (web && filled)
                  _WebCountLine(
                    line: webCountLine(parsed!),
                    recognized: recognized,
                  ),
                if (welcome)
                  ForgeTonalButton(
                    key: MobileKeys.webTryExample,
                    label: webTryExampleLabel,
                    icon: ForgeIcons.sparkles,
                    height: 44,
                    radius: 12,
                    fontSize: 15,
                    expand: true,
                    onPressed: () => widget.onText(webExampleDecklist),
                  ),
                if (web && filled && !failed && thumbs != null)
                  WebYourCards(
                    key: MobileKeys.webThumbs,
                    text: text,
                    print: state.settings.print,
                    thumbnailImage: thumbs,
                    compact: true,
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
                        onTap: canGo ? widget.onTokens : null,
                      ),
                    ],
                  ),
                  if (!web) _UpscaleNote(),
                ],
                if (welcome)
                  _WebHowRow(
                    onTap: () => WebHowSheet.show(
                      context,
                      onTryExample: () => widget.onText(webExampleDecklist),
                    ),
                  ),
                if (web) const WebMention.short(key: MobileKeys.webMention),
              ],
            ),
          ),
        ),
        MobileFooter(
          child: !web
              // FT-049 : « Visualiser les cartes » (secondaire) au-dessus de
              // « Forger » (primaire), qui lance la forge comme sur desktop.
              ? Column(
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
                )
              // FT-089 : « Forger » seul sans decklist ; sinon côte à côte.
              : Row(
                  spacing: 10,
                  children: [
                    if (filled)
                      Expanded(
                        child: MobileSecondaryButton(
                          key: MobileKeys.previewCardsButton,
                          label: webPreviewCardsLabel,
                          icon: ForgeIcons.grid,
                          height: 48,
                          horizontalPadding: 12,
                          radius: 12,
                          fontSize: 15,
                          singleLine: true,
                          onPressed: canGo ? widget.onPreview : null,
                        ),
                      ),
                    Expanded(
                      child: MobilePrimaryButton(
                        key: MobileKeys.forgeButton,
                        label: forgeLabel,
                        icon: ForgeIcons.hammer,
                        onPressed: canGo ? widget.onForge : null,
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
    if (!web) return content;
    // Le décor reste un fond sous tout l'écran, vide avec une decklist : le
    // champ ne change pas de parent, le clavier reste ouvert.
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: _WebHeroDecor.height,
          child: welcome && thumbs != null
              ? _WebHeroDecor(thumbnailImage: thumbs)
              : const SizedBox.shrink(),
        ),
        Positioned.fill(child: content),
      ],
    );
  }
}

/// FT-089 : décor d'accroche (A2), fixe, hors sémantique et hors touches.
class _WebHeroDecor extends StatelessWidget {
  const _WebHeroDecor({required this.thumbnailImage});

  final ThumbnailImage thumbnailImage;

  static const double height = 250;

  @override
  Widget build(BuildContext context) {
    Widget card(int i, double right, double top, double degrees) {
      final c = webShowcaseMobile[i];
      return Positioned(
        right: right,
        top: top,
        child: Transform.rotate(
          angle: degrees * math.pi / 180,
          child: Container(
            width: 78,
            height: 109,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              boxShadow: const [
                BoxShadow(
                  color: Color.fromRGBO(25, 30, 37, .28),
                  blurRadius: 20,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: WebCardTile(
              name: c.name,
              image: thumbnailImage(c.image),
              radius: 6,
              nameSize: 8,
            ),
          ),
        ),
      );
    }

    return ExcludeSemantics(
      child: IgnorePointer(
        child: WebHeroBackground(
          key: MobileKeys.webHero,
          fadeToBg: true,
          child: ClipRect(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                card(0, 66, 58, -14),
                card(1, 22, 40, -2),
                card(2, -22, 58, 11),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// FT-089 : accroche, largeur écran − 162 entre 160 et 228 (hors des cartes
/// du décor).
class _WebHeroText extends StatelessWidget {
  const _WebHeroText();

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final width = (MediaQuery.sizeOf(context).width - 162).clamp(160.0, 228.0);
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 4),
        child: SizedBox(
          key: MobileKeys.webHeroTitle,
          width: width,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              Semantics(
                header: true,
                child: Text(
                  webHeroTitle,
                  style: ForgeText.ui(
                    24,
                    color: c.fg1,
                    weight: FontWeight.w700,
                    height: 1.15,
                  ).copyWith(letterSpacing: -0.02 * 24),
                ),
              ),
              Text(
                webHeroLineMobile,
                style: ForgeText.ui(14, color: c.fg2, height: 1.45),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WebExampleStrip extends StatelessWidget {
  const _WebExampleStrip({required this.onClear});

  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      key: MobileKeys.webExampleStrip,
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      decoration: BoxDecoration(
        color: c.prbg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        spacing: 8,
        children: [
          Icon(ForgeIcons.sparkles, size: 16, color: c.prt),
          Expanded(
            child: Text(
              webExampleLoadedMobile,
              style: ForgeText.ui(13.5, color: c.fg1, height: 1.35),
            ),
          ),
          ForgeGhostButton(
            key: MobileKeys.webClearExample,
            label: webClearLabel,
            color: c.prt,
            height: 44,
            fontSize: 14,
            onPressed: onClear,
          ),
        ],
      ),
    );
  }
}

class _WebCountLine extends StatelessWidget {
  const _WebCountLine({required this.line, required this.recognized});

  final String line;
  final bool recognized;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Row(
      key: MobileKeys.webCountLine,
      spacing: 8,
      children: [
        Icon(
          recognized ? ForgeIcons.checkCircle : ForgeIcons.alert,
          size: 16,
          color: recognized ? c.ok : c.wa,
        ),
        Expanded(
          child: Text(line, style: ForgeText.ui(13, color: c.fg3)),
        ),
      ],
    );
  }
}

/// « Comment ça marche › 3 étapes » : ouvre la feuille A2b.
class _WebHowRow extends StatelessWidget {
  const _WebHowRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Material(
      color: c.sf2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: c.hl),
      ),
      clipBehavior: Clip.antiAlias,
      child: MobileNavRow(
        key: MobileKeys.webHowRow,
        icon: ForgeIcons.info,
        label: webHowItWorksLabel,
        value: webHowStepsValue,
        onTap: onTap,
      ),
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
