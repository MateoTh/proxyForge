import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/decklist_parser.dart';
import '../../cubit/forge_state.dart';
import '../../formats.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../mobile_formats.dart';
import '../mobile_keys.dart';
import '../widgets/mobile_buttons.dart';
import '../widgets/mobile_error_card.dart';
import '../widgets/mobile_top_bar.dart';
import '../../web/web_decklist_field.dart';
import '../../web/web_formats.dart';
import '../../web/web_home_view.dart' show WebDecklistStatus, WebLink;
import '../../web/web_mention.dart';
import '../../web/web_sheet.dart';
import '../../web/web_strokes.dart';
import '../../widgets/card_tile.dart';

/// Écran decklist et Erreur bloquante, dans l'app et le web étroit : la
/// composition W8 (FT-105, FT-108).
class MobileHomeScreen extends StatefulWidget {
  const MobileHomeScreen({
    super.key,
    required this.state,
    required this.onText,
    required this.onForge,
    required this.onSettings,
    required this.onRetry,
    required this.onPreview,
    this.onEdit,
    this.onHome,
    this.isWeb = false,
    this.thumbnailImage,
    this.onPickFile,
    this.firstPrintings,
  }) : assert(!isWeb || thumbnailImage != null);

  /// FT-105 : « Choisir un fichier… » (web).
  final VoidCallback? onPickFile;

  /// Web : première impression des lignes sans extension (planche).
  final Future<Map<String, Uri>> Function(Set<String> names)? firstPrintings;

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

  /// « Modifier la decklist » de la carte d'erreur (FIX FT-112), avant que
  /// le champ prenne le focus.
  final VoidCallback? onEdit;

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
    return _page(c, state, failed: failed);
  }

  /// Écran decklist (FT-105 W8 sur le web étroit, FT-108 dans l'app) : titre
  /// 44 à la fin orange, accroche, carte decklist (champ 118, ligne d'état,
  /// liens « Choisir un fichier… » et « Essayer un exemple » sur le web,
  /// « Coller » dans l'app), « Changer les artworks » et « Forger » en 48,
  /// la planche en décor, la mention courte ; traits sous le contenu à partir
  /// de y = 160. L'erreur bloquante garde sa carte (règle 1). Dans l'app :
  /// « Effacer » sur la ligne d'état, lignes non reconnues sous la carte.
  Widget _page(ForgeColors c, ForgeState state, {required bool failed}) {
    final web = widget.isWeb;
    final text = state.input.text ?? '';
    final filled = state.hasDecklist;
    final example = web && text == webExampleDecklist;
    final parsed = _parser.parse(text);
    final recognized = parsed.entries.isNotEmpty;
    // FT-089 : sur le web, Aperçu et Forger demandent une carte reconnue.
    final canGo = state.canForge && recognized;
    final thumbs = widget.thumbnailImage ?? cardThumbnail;
    final unrecognized = web || failed
        ? null
        : mobileUnrecognizedLabel(parsed.unrecognized);

    final card = Container(
      decoration: BoxDecoration(
        color: c.sf,
        border: Border.all(color: c.fg1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WebDecklistField(
            key: MobileKeys.decklistField,
            text: text,
            height: 118,
            hint: webDecklistPlaceholderMobile,
            compact: true,
            focusNode: _focus,
            onChanged: widget.onText,
          ),
          if (example)
            WebDecklistStatus(
              key: MobileKeys.webExampleStrip,
              text: webExampleLoadedMobile,
              ok: true,
              clearKey: MobileKeys.webClearExample,
              onClear: () => widget.onText(''),
            )
          else if (filled)
            WebDecklistStatus(
              key: MobileKeys.webCountLine,
              text: webCountLine(parsed),
              ok: recognized,
              clearKey: web ? null : MobileKeys.clearButton,
              onClear: web ? null : () => widget.onText(''),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.bd)),
            ),
            // Faute de place, « Essayer un exemple » passe dessous.
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                WebLink(
                  key: MobileKeys.webChooseFile,
                  label: webChooseFileLabel,
                  height: 44,
                  onPressed: widget.onPickFile,
                ),
                if (web)
                  WebLink(
                    key: MobileKeys.webTryExample,
                    label: webTryExampleShortLabel,
                    height: 44,
                    onPressed: () => widget.onText(webExampleDecklist),
                  )
                else
                  WebLink(
                    key: MobileKeys.pasteButton,
                    label: pasteLabel,
                    height: 44,
                    onPressed: _paste,
                  ),
              ],
            ),
          ),
        ],
      ),
    );

    return Column(
      children: [
        MobileTopBar(
          onSettings: widget.onSettings,
          onBack: widget.onHome,
          // Sans Accueil (web, tests) : la barre marque (FT-070).
          title: widget.onHome == null ? null : deckFlowTitle,
        ),
        Expanded(
          child: Stack(
            children: [
              const Positioned(
                left: 0,
                top: 160,
                right: 0,
                bottom: 0,
                child: WebStrokes(
                  bars: WebStrokes.phone,
                  length: 1200,
                  zoneKey: MobileKeys.webStrokes,
                ),
              ),
              Positioned.fill(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 14,
                    children: [
                      Semantics(
                        header: true,
                        child: Text.rich(
                          key: MobileKeys.webHeroTitle,
                          TextSpan(
                            style: ForgeText.display(
                              ForgeSize.screen,
                              color: c.fg1,
                            ).copyWith(height: .92),
                            children: [
                              const TextSpan(text: webHeroTitleLead),
                              TextSpan(
                                text: webHeroTitleAccent,
                                style: TextStyle(color: c.prt),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Text(
                        webHeroLine,
                        style: ForgeText.ui(ForgeSize.body, color: c.fg3),
                      ),
                      card,
                      // Fond `bg` à la largeur du texte : les traits ne
                      // barrent pas la ligne.
                      if (unrecognized != null)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: ColoredBox(
                            color: c.bg,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                key: MobileKeys.unrecognizedLine,
                                mainAxisSize: MainAxisSize.min,
                                spacing: 8,
                                children: [
                                  Icon(ForgeIcons.alert, size: 16, color: c.wa),
                                  Flexible(
                                    child: Text(
                                      unrecognized,
                                      style: ForgeText.ui(
                                        ForgeSize.body,
                                        color: c.fg1,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      if (failed)
                        MobileErrorCard(
                          failure: state.failure!,
                          onRetry: widget.onRetry,
                          onEdit: () {
                            widget.onEdit?.call();
                            _focus.requestFocus();
                          },
                        ),
                      // Fond `bg` : les traits passent derrière, pas à
                      // travers un bouton inerte.
                      ColoredBox(
                        color: c.bg,
                        child: MobileSecondaryButton(
                          key: MobileKeys.previewCardsButton,
                          label: changeArtworksLabel,
                          icon: ForgeIcons.image,
                          height: 48,
                          onPressed: canGo ? widget.onPreview : null,
                        ),
                      ),
                      ColoredBox(
                        color: c.bg,
                        child: MobilePrimaryButton(
                          key: MobileKeys.forgeButton,
                          label: forgeLabel,
                          icon: ForgeIcons.hammer,
                          onPressed: canGo ? widget.onForge : null,
                        ),
                      ),
                      Center(
                        child: WebSheet(
                          sheetKey: MobileKeys.webSheet,
                          text: text,
                          print: state.settings.print,
                          thumbnailImage: thumbs,
                          firstPrintings: widget.firstPrintings,
                          maxWidth: 250,
                          maxHeight: 1000,
                          slug: false,
                        ),
                      ),
                      const WebMention.short(key: MobileKeys.webMention),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
