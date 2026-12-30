import '../../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../../cubit/forge_state.dart';
import '../../motion/phase_motion.dart';
import '../../motion/home_motion.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../mobile_keys.dart';
import '../widgets/mobile_buttons.dart';
import '../widgets/mobile_error_card.dart';
import '../widgets/mobile_top_bar.dart';
import '../../web/web_decklist_field.dart';
import '../../web/web_home_view.dart' show WebDecklistStatus, WebLink;
import '../../web/web_mention.dart';
import '../../web/web_sheet.dart';
import '../../web/web_strokes.dart';
import '../../motion/toast_presence.dart';
import '../../widgets/card_search_field.dart';
import '../../widgets/card_tile.dart';
import '../../widgets/game_scope.dart';
import '../../widgets/game_title.dart';
import '../../../domain/game/deck_detection.dart';
import '../../widgets/deck_game_notice.dart';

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
    this.search,
  }) : assert(!isWeb || thumbnailImage != null);

  /// FT-140 : la recherche d'une carte ; `null` : le jeu n'en a pas.
  final CardSearchActions? search;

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

class _MobileHomeScreenState extends State<MobileHomeScreen>
    with WidgetsBindingObserver {
  final _focus = FocusNode();

  // FT-140 : le bloc monte sous la barre quand on cherche.
  final _searchFocus = FocusNode();
  final _scroll = ScrollController();
  final _block = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _searchFocus.addListener(_raiseBlock);
  }

  /// Le clavier monte : la page se raccourcit, le bloc reste en haut.
  @override
  void didChangeMetrics() => _raiseBlock();

  /// Le bloc à 8 sous la barre (T7), pour laisser à la liste la place
  /// au-dessus du clavier.
  void _raiseBlock() {
    if (!_searchFocus.hasFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final block = _block.currentContext?.findRenderObject();
      if (!mounted || block == null || !_scroll.hasClients) return;
      final top = RenderAbstractViewport.of(block).getOffsetToReveal(block, 0);
      _scroll.jumpTo(
        (top.offset - 8).clamp(0.0, _scroll.position.maxScrollExtent),
      );
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchFocus.dispose();
    _scroll.dispose();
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
    // FT-128 MA7 : signaux du roulement et du tremblement, d'un état à
    // l'autre ; l'exemple n'existe que sur le web.
    return HomeCues(
      input: state.input,
      example: widget.isWeb ? GameScope.copyOf(context).exampleDecklist : null,
      builder: (context, roll, shake) =>
          _page(c, state, failed: failed, roll: roll, shake: shake),
    );
  }

  /// Écran decklist (FT-105 W8 sur le web étroit, FT-108 dans l'app) : titre
  /// 44 à la fin orange, accroche, carte decklist (champ 118, ligne d'état,
  /// liens « Choisir un fichier… » et « Essayer un exemple » sur le web,
  /// « Coller » dans l'app), « Changer les artworks » et « Forger » en 48,
  /// la planche en décor, la mention courte ; traits sous le contenu à partir
  /// de y = 160. L'erreur bloquante garde sa carte (règle 1). Dans l'app :
  /// « Effacer » sur la ligne d'état, lignes non reconnues sous la carte.
  Widget _page(
    ForgeColors c,
    ForgeState state, {
    required bool failed,
    MotionCue? roll,
    MotionCue? shake,
  }) {
    final web = widget.isWeb;
    final text = state.input.text ?? '';
    final filled = state.hasDecklist;
    final copy = GameScope.copyOf(context);
    final example = web && text == copy.exampleDecklist;
    final parsed = GameScope.parserOf(context).parse(text);
    final recognized = parsed.entries.isNotEmpty;
    // FT-089 : sur le web, Aperçu et Forger demandent une carte reconnue.
    final canGo = state.canForge && recognized;
    final thumbs = widget.thumbnailImage ?? cardThumbnail;
    final unrecognized = web || failed
        ? null
        : AppStrings.of(context).mobileUnrecognizedLabel(parsed.unrecognized);

    Widget cardWith(Widget? field) => Container(
      key: _block,
      decoration: BoxDecoration(
        color: c.sf,
        border: Border.all(color: c.fg1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (field != null)
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.bd)),
              ),
              child: field,
            ),
          WebDecklistField(
            key: MobileKeys.decklistField,
            text: text,
            height: 118,
            hint: GameScope.copyOf(context).placeholderShort,
            compact: true,
            focusNode: _focus,
            onChanged: widget.onText,
            highlight: state.cardAdded?.line,
          ),
          if (filled && GameScope.maybeOf(context)?.detect(text) is! DeckFits?)
            DeckGameNotice(text: text, onClear: () => widget.onText(''))
          else if (example)
            WebDecklistStatus(
              key: MobileKeys.webExampleStrip,
              text: AppStrings.of(context).webExampleLoadedMobile,
              ok: true,
              clearKey: MobileKeys.webClearExample,
              onClear: () => widget.onText(''),
            )
          else if (filled)
            WebDecklistStatus(
              key: MobileKeys.webCountLine,
              text: AppStrings.of(context).webCountLine(parsed),
              ok: recognized,
              counts: true,
              roll: roll,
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
                  label: AppStrings.of(context).webChooseFileLabel,
                  height: 44,
                  onPressed: widget.onPickFile,
                ),
                if (web)
                  WebLink(
                    key: MobileKeys.webTryExample,
                    label: AppStrings.of(context).webTryExampleShortLabel,
                    height: 44,
                    onPressed: () => widget.onText(copy.exampleDecklist),
                  )
                else
                  WebLink(
                    key: MobileKeys.pasteButton,
                    label: AppStrings.of(context).pasteLabel,
                    height: 44,
                    onPressed: _paste,
                  ),
              ],
            ),
          ),
        ],
      ),
    );

    final search = widget.search;
    final card = search == null
        ? cardWith(null)
        : CardSearchBlock(
            search: state.cardSearch,
            actions: search,
            deck: text,
            thumbnailImage: thumbs,
            // Le filet du bloc, la ligne du champ (6 + 40 + 6) et son filet.
            listTop: 54,
            phone: true,
            focusNode: _searchFocus,
            builder: (context, field) => cardWith(field),
          );

    return Column(
      children: [
        MobileTopBar(
          onSettings: widget.onSettings,
          onBack: widget.onHome,
          // Sans Accueil (web, tests) : la barre marque (FT-070).
          title: widget.onHome == null
              ? null
              : AppStrings.of(context).deckFlowTitle,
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
              // FT-128 (MA13) : le contenu glisse ; la barre et les traits
              // du fond restent en place.
              Positioned.fill(
                child: PhaseSlide(
                  child: SingleChildScrollView(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 14,
                      children: [
                        // FT-114 : trois lignes, le nom du jeu est le
                        // sélecteur (liste de 240).
                        const GameTitle(
                          key: MobileKeys.webHeroTitle,
                          size: ForgeSize.screen,
                          listWidth: 240,
                        ),
                        Text(
                          AppStrings.of(context).webHeroLine,
                          style: ForgeText.ui(ForgeSize.body, color: c.fg3),
                        ),
                        card,
                        // Fond `bg` à la largeur du texte : les traits ne
                        // barrent pas la ligne.
                        if (unrecognized != null)
                          Align(
                            alignment: Alignment.centerLeft,
                            // FT-128 MA7 : nouvelle ligne fautive.
                            child: NoticeShake(
                              color: c.wa,
                              cue: shake,
                              child: ColoredBox(
                                color: c.bg,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 2,
                                  ),
                                  child: Row(
                                    key: MobileKeys.unrecognizedLine,
                                    mainAxisSize: MainAxisSize.min,
                                    spacing: 8,
                                    children: [
                                      Icon(
                                        ForgeIcons.alert,
                                        size: 16,
                                        color: c.wa,
                                      ),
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
                            label: AppStrings.of(context).changeArtworksLabel,
                            icon: ForgeIcons.image,
                            height: 48,
                            onPressed: canGo ? widget.onPreview : null,
                          ),
                        ),
                        ColoredBox(
                          color: c.bg,
                          child: MobilePrimaryButton(
                            key: MobileKeys.forgeButton,
                            label: AppStrings.of(context).forgeLabel,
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
              ),
              // FT-140 : au-dessus du clavier, la page l'a déjà retiré.
              Positioned(
                left: 16,
                right: 16,
                bottom: 16 + MediaQuery.paddingOf(context).bottom,
                child: ToastPresence(
                  toast: search?.banner(context, state.cardAdded),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
