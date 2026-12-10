import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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
import '../widgets/mobile_decklist_field.dart';
import '../widgets/mobile_error_card.dart';
import '../widgets/mobile_footer.dart';
import '../widgets/mobile_top_bar.dart';
import '../../web/web_decklist_field.dart';
import '../../web/web_formats.dart';
import '../../web/web_home_view.dart' show WebDecklistStatus, WebLink;
import '../../web/web_mention.dart';
import '../../web/web_sheet.dart';
import '../../web/web_strokes.dart';
import '../../widgets/card_tile.dart';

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
    required this.onPreview,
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
    if (!widget.isWeb) return _app(c, state, failed: failed);
    return _web(c, state, failed: failed);
  }

  /// Accueil web sur téléphone (FT-105, W8) : titre 44 à la fin orange,
  /// accroche, carte decklist (champ 118, ligne d'état, liens « Choisir un
  /// fichier… » et « Essayer un exemple »), « Changer les artworks » et
  /// « Forger » en 48, la planche en décor, la mention courte ; traits sous
  /// le contenu à partir de y = 160. L'erreur bloquante garde sa carte
  /// (règle 1).
  Widget _web(ForgeColors c, ForgeState state, {required bool failed}) {
    final text = state.input.text ?? '';
    final filled = state.hasDecklist;
    final example = text == webExampleDecklist;
    final parsed = _parser.parse(text);
    final recognized = parsed.entries.isNotEmpty;
    // FT-089 : sur le web, Aperçu et Forger demandent une carte reconnue.
    final canGo = state.canForge && recognized;
    final thumbs = widget.thumbnailImage!;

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
                WebLink(
                  key: MobileKeys.webTryExample,
                  label: webTryExampleShortLabel,
                  height: 44,
                  onPressed: () => widget.onText(webExampleDecklist),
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
                      if (failed)
                        MobileErrorCard(
                          failure: state.failure!,
                          onRetry: widget.onRetry,
                          onEdit: _focus.requestFocus,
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

  /// Repos de l'app (FT-101, MB2) : champ qui prend la place libre, ligne
  /// compteur avec « Coller » et « Effacer », ligne non reconnue, puces des
  /// réglages, note upscale (FT-103 : plus de ligne Jetons) ; pied
  /// « Changer les artworks » / « Forger ». L'erreur bloquante garde sa
  /// carte (règle 1).
  Widget _app(ForgeColors c, ForgeState state, {required bool failed}) {
    final text = state.input.text ?? '';
    final draft = decklistDraft(text);
    final unrecognized = mobileUnrecognizedLabel(draft.unrecognized);
    final canGo = state.canForge;
    return Column(
      children: [
        MobileTopBar(
          onSettings: widget.onSettings,
          onBack: widget.onHome,
          // Sans Accueil (web, tests) : la barre marque (FT-070).
          title: widget.onHome == null ? null : deckFlowTitle,
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 12,
                      children: [
                        Expanded(
                          // Le champ prend la place libre : il ne compte que
                          // pour 180 dans la hauteur du contenu, quel que
                          // soit son texte (qui défile en lui).
                          child: _IntrinsicHeight(
                            height: 180,
                            child: MobileDecklistField(
                              key: MobileKeys.decklistField,
                              text: text,
                              focusNode: _focus,
                              onChanged: widget.onText,
                              height: null,
                              highlighted: true,
                            ),
                          ),
                        ),
                        _CountRow(
                          draft: draft,
                          onPaste: _paste,
                          onClear: text.isEmpty
                              ? null
                              : () => widget.onText(''),
                        ),
                        if (failed)
                          MobileErrorCard(
                            failure: state.failure!,
                            onRetry: widget.onRetry,
                            onEdit: _focus.requestFocus,
                          )
                        else ...[
                          if (unrecognized != null)
                            Row(
                              spacing: 8,
                              children: [
                                Icon(ForgeIcons.alert, size: 16, color: c.wa),
                                Expanded(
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
                          _SettingChips(
                            chips: mobileSettingsChips(state.settings),
                            onTap: widget.onSettings,
                          ),
                          Text(
                            mobileUpscaleNote,
                            style: ForgeText.ui(
                              ForgeSize.caption,
                              color: c.fg3,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        MobileFooter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              MobileSecondaryButton(
                key: MobileKeys.previewCardsButton,
                label: changeArtworksLabel,
                icon: ForgeIcons.image,
                height: 48,
                onPressed: canGo ? widget.onPreview : null,
              ),
              MobilePrimaryButton(
                key: MobileKeys.forgeButton,
                label: forgeLabel,
                icon: ForgeIcons.hammer,
                onPressed: canGo ? widget.onForge : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Annonce [height] comme hauteur intrinsèque de son enfant.
class _IntrinsicHeight extends SingleChildRenderObjectWidget {
  const _IntrinsicHeight({required this.height, super.child});

  final double height;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderIntrinsicHeight(height);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderIntrinsicHeight renderObject,
  ) => renderObject.height = height;
}

class _RenderIntrinsicHeight extends RenderProxyBox {
  _RenderIntrinsicHeight(this._height);

  double _height;
  set height(double value) {
    if (value == _height) return;
    _height = value;
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicHeight(double width) => _height;

  @override
  double computeMaxIntrinsicHeight(double width) => _height;
}

/// Ligne compteur (MB2) : « 23 cartes reconnues » gras (« Aucune carte
/// reconnue » en `er`), puis les liens « Coller » et « Effacer ».
class _CountRow extends StatelessWidget {
  const _CountRow({
    required this.draft,
    required this.onPaste,
    required this.onClear,
  });

  final DecklistDraft draft;
  final VoidCallback onPaste;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final label = draft.hasCards
        ? recognizedCardsLabel(draft.cardCount)
        : draft.noCardRecognized
        ? noCardRecognizedLabel
        : null;
    Widget link(Key key, String text, VoidCallback? onTap) => TextButton(
      key: key,
      onPressed: onTap,
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        shape: const RoundedRectangleBorder(),
        foregroundColor: c.fg1,
        disabledForegroundColor: c.fg4,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(
        text,
        style:
            ForgeText.ui(
              ForgeSize.body,
              color: onTap == null ? c.fg4 : c.fg1,
            ).copyWith(
              decoration: TextDecoration.underline,
              decorationColor: onTap == null ? c.fg4 : c.fg1,
            ),
      ),
    );
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: label == null
              ? const SizedBox.shrink()
              : Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(
                    ForgeSize.body,
                    color: draft.hasCards ? c.fg1 : c.er,
                    weight: FontWeight.w700,
                  ),
                ),
        ),
        link(MobileKeys.pasteButton, pasteLabel, onPaste),
        link(MobileKeys.clearButton, clearDecklistLabel, onClear),
      ],
    );
  }
}

/// Puces des réglages (MB2), en lecture seule : 26 de haut, marges 8, mono
/// `caption` sur `sf2`. La rangée entière (44 au moins) ouvre les Réglages.
class _SettingChips extends StatelessWidget {
  const _SettingChips({required this.chips, required this.onTap});

  final List<String> chips;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Semantics(
      button: true,
      child: GestureDetector(
        key: MobileKeys.settingsChips,
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final chip in chips)
                  Container(
                    height: 26,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    color: c.sf2,
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        chip,
                        style: ForgeText.mono(ForgeSize.caption, color: c.fg1),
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
}
