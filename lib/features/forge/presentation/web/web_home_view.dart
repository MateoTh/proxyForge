import '../../../../l10n/app_strings.dart';

import 'dart:typed_data';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';

import '../../domain/ports/pickers.dart' show isDeckArchiveName;
import '../../domain/print_planner.dart';
import '../deck_transfer_formats.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../motion/home_motion.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import '../motion/toast_presence.dart';
import '../widgets/card_search_field.dart';
import '../widgets/card_tile.dart';
import '../widgets/forge_buttons.dart';
import 'web_app_bar.dart';
import 'web_decklist_field.dart';
import 'web_mention.dart';
import 'web_sheet.dart';
import '../../domain/models/forge_settings.dart';
import '../widgets/scale_segmented.dart';
import '../widgets/game_title.dart';
import '../widgets/game_scope.dart';
import '../../domain/game/deck_detection.dart';
import '../widgets/deck_game_notice.dart';
import '../widgets/card_format_scope.dart';

/// Accueil ordinateur du web (FT-105, maquette page 7, W1 à W4 ; phase idle,
/// ≥ 720 px), monté sous la barre : à gauche le titre, l'accroche, la carte
/// decklist et la ligne d'étapes, la mention en bas ; à droite une vraie
/// page du PDF ([WebSheet]). Les traits sont posés par `ForgePage`, sous la
/// barre.
///
/// La carte decklist et son champ gardent leur place dans l'arbre d'un état
/// à l'autre (focus et curseur conservés).
class WebHomeView extends StatelessWidget {
  const WebHomeView({
    super.key,
    required this.state,
    required this.thumbnailImage,
    required this.onText,
    required this.onFile,
    required this.onPickFile,
    required this.onPreview,
    required this.onForge,
    this.firstPrintings,
    this.focusNode,
    this.onScale,
    this.stepsLine,
    this.below,
    this.showPreview = true,
    this.showStatus = true,
    this.onArchive,
    this.onCancelImport,
    this.isWeb = true,
    this.search,
  });

  /// FT-140 : la recherche d'une carte ; `null` : le jeu n'en a pas.
  final CardSearchActions? search;

  /// FT-121 : un deck `.zip` déposé ; `null` : la carte n'en prend pas.
  final void Function(String name, Uint8List bytes)? onArchive;

  /// FT-121 : « Annuler » de la lecture d'un deck.
  final VoidCallback? onCancelImport;

  /// FT-121 : « rechargez la page » au lieu de « mettez l'app à jour ».
  final bool isWeb;

  /// Erreur : la carte d'erreur dit déjà ce que dirait la ligne d'état.
  final bool showStatus;

  /// FT-107 (desktop) : l'échelle dans le pied de la carte, à la place
  /// d'« Essayer avec un exemple ».
  final ValueChanged<Scale>? onScale;

  /// Ligne d'étapes (desktop : `desktopStepsLineFor`) ; `null` : celle du
  /// web pour le jeu courant (FT-114).
  final List<String>? stepsLine;

  /// FT-107 : sous la carte, à la place de la ligne d'étapes (notice
  /// desktop, carte d'erreur).
  final Widget? below;

  /// Erreur : « Changer les artworks » n'est pas proposé (FT-092).
  final bool showPreview;

  final ForgeState state;
  final ThumbnailImage thumbnailImage;
  final ValueChanged<String> onText;
  final void Function(String name, String text) onFile;
  final VoidCallback onPickFile;
  final VoidCallback onPreview;
  final VoidCallback onForge;

  /// Première impression des lignes sans extension (planche).
  final Future<Map<String, Uri>> Function(Set<String> names)? firstPrintings;

  final FocusNode? focusNode;

  /// Largeur de la colonne gauche, hors marge (maquette : 600, marge de 48
  /// en plus, `box-sizing: content-box`).
  static const double leftWidth = 600;

  /// Bord gauche de la planche (maquette : 692).
  static const double sheetLeft = 692;

  /// Largeur minimale de la feuille pour la montrer.
  static const double minSheetWidth = 240;

  /// FT-111 : largeur maximale de la composition (titre, carte, planche).
  static const double maxComposition = 1600;

  /// FT-111 : décalage de la composition, centrée dans [maxComposition] au
  /// plus ; 0 jusqu'à 1600 de large.
  static double offsetFor(double width) =>
      width > maxComposition ? (width - maxComposition) / 2 : 0;

  @override
  Widget build(BuildContext context) {
    final text = state.input.text ?? '';
    final filled = state.hasDecklist;
    // FT-114 : la decklist se lit avec le parseur du jeu, l'exemple est le
    // sien.
    final parsed = GameScope.parserOf(context).parse(text);
    final recognized = parsed.entries.isNotEmpty;
    final example = text == GameScope.copyOf(context).exampleDecklist;
    final canGo = state.canForge && recognized;
    final print = state.settings.print;

    // FT-128 MA7 : signaux du roulement et du tremblement, d'un état à
    // l'autre.
    return HomeCues(
      input: state.input,
      example: GameScope.copyOf(context).exampleDecklist,
      builder: (context, roll, shake) => LayoutBuilder(
        builder: (context, box) {
          final width = box.maxWidth;
          final padX = WebAppBar.padFor(width);
          // FT-111 : au-delà de 1600, la composition se décale vers le centre.
          final o = offsetFor(width);
          final composition = width - 2 * o;
          final column = (composition - 2 * padX).clamp(0.0, leftWidth);
          final sheetWidth = composition - sheetLeft - 28;
          final pageHeight = box.maxHeight + WebAppBar.height;

          final left = SizedBox(
            width: column,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 20,
              children: [
                const _Title(),
                Builder(
                  builder: (context) => Text(
                    AppStrings.of(context).webHeroLine,
                    style: ForgeText.ui(
                      ForgeSize.title,
                      color: ForgeColors.of(context).fg3,
                      height: 1.3,
                    ),
                  ),
                ),
                _DecklistCard(
                  text: text,
                  filled: filled,
                  example: example,
                  countLine: AppStrings.of(context).webCountLine(parsed),
                  roll: roll,
                  showStatus: showStatus,
                  recognized: recognized,
                  focusNode: focusNode,
                  onText: onText,
                  onFile: onFile,
                  onPickFile: onPickFile,
                  onPreview: !showPreview ? null : (canGo ? onPreview : null),
                  showPreview: showPreview,
                  onForge: canGo ? onForge : null,
                  scale: onScale == null ? null : state.settings.scale,
                  onScale: onScale,
                  onArchive: onArchive,
                  onCancelImport: onCancelImport,
                  deckImport: state.deckImport,
                  search: search,
                  searchState: state.cardSearch,
                  cardAdded: state.cardAdded,
                  thumbnailImage: thumbnailImage,
                  isWeb: isWeb,
                ),
                if (below case final below?)
                  // FT-128 MA7 : l'avis des lignes non reconnues tremble.
                  below.key == ForgeKeys.decklistNotice
                      ? NoticeShake(
                          color: ForgeColors.of(context).wa,
                          cue: shake,
                          child: below,
                        )
                      : below
                else if (!filled)
                  _StepsLine(
                    steps:
                        stepsLine ??
                        AppStrings.of(context)
                            .webStepsLineFor(GameScope.copyOf(context)),
                  ),
              ],
            ),
          );

          final scroll = CustomScrollView(
            // La page est courte : tout est construit, même sous le pli.
            cacheExtent: 4000,
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(o + padX, 24, o + padX, 0),
                sliver: SliverToBoxAdapter(
                  child: Align(alignment: Alignment.centerLeft, child: left),
                ),
              ),
              // FT-130 : la hauteur du pied se mesure à la largeur de la
              // colonne (marge droite = le reste de la page), sinon la mention
              // est comptée sur une ligne de trop peu et sa fin coupée, sans
              // défilement possible.
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    o + padX,
                    24,
                    width - (o + padX) - column,
                    18,
                  ),
                  child: const Align(
                    alignment: Alignment.bottomLeft,
                    child: WebMention.long(key: ForgeKeys.webMention),
                  ),
                ),
              ),
            ],
          );

          // FT-140 : le message de la carte ajoutée, centré sur la carte
          // decklist, à 72 du bas.
          final toast = Positioned(
            left: o + padX,
            width: column,
            bottom: 72,
            child: ToastPresence(
              toast: search?.banner(context, state.cardAdded),
            ),
          );
          if (sheetWidth < minSheetWidth) {
            return Stack(
              children: [
                Positioned.fill(child: scroll),
                toast,
              ],
            );
          }

          // La colonne de la planche est centrée dans la page (barre
          // comprise), jamais à moins de 80 du haut.
          final maxSheetHeight =
              pageHeight - WebAppBar.height - 2 * 28 - WebSheet.slugRoom;
          final grid = PrintPlanner.gridFor(
            print,
            // FT-118 : la carte du jeu.
            format: CardFormatScope.of(context),
          );
          // FT-111 : sans plafond, la planche prend la hauteur disponible.
          final k = [
            sheetWidth / grid.pageWidth,
            maxSheetHeight / grid.pageHeight,
          ].reduce((a, b) => a < b ? a : b);
          final columnHeight = WebSheet.slugRoom + grid.pageHeight * k;
          final top = ((pageHeight - columnHeight) / 2).clamp(80.0, 1e9);

          return Stack(
            children: [
              Positioned.fill(child: scroll),
              Positioned(
                left: o + sheetLeft,
                top: top - WebAppBar.height,
                child: WebSheet(
                  text: text,
                  print: print,
                  thumbnailImage: thumbnailImage,
                  firstPrintings: firstPrintings,
                  maxWidth: sheetWidth,
                  maxHeight: maxSheetHeight,
                ),
              ),
              toast,
            ],
          );
        },
      ),
    );
  }
}

/// Titre (W1) : `display` 84, interligne 0,92 ; la fin en `prt`. FT-114 :
/// trois lignes, le nom du jeu est le sélecteur.
class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) =>
      const GameTitle(key: ForgeKeys.webTitle, size: ForgeSize.webTitle);
}

/// « 01 Collez votre decklist. 02 … » (W1), numéros en mono `fg3`.
class _StepsLine extends StatelessWidget {
  const _StepsLine({required this.steps});

  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final number = ForgeText.mono(ForgeSize.caption, color: c.fg3);
    final s = steps;
    return Text.rich(
      key: ForgeKeys.webSteps,
      TextSpan(
        style: ForgeText.ui(ForgeSize.body, color: c.fg1, height: 1.6),
        children: [
          for (var i = 0; i < 3; i++) ...[
            TextSpan(text: '${s[2 * i]} ', style: number),
            TextSpan(text: '${s[2 * i + 1]} '),
          ],
          TextSpan(
            text: s[6],
            style: TextStyle(color: c.fg3),
          ),
        ],
      ),
    );
  }
}

/// Lien de la charte : souligné, `body` gras, 32 de haut.
class WebLink extends StatelessWidget {
  const WebLink({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 32,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final icon = this.icon;
    return InkWell(
      onTap: onPressed,
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              if (icon != null) Icon(icon, size: 16, color: c.fg1),
              Text(
                label,
                style:
                    ForgeText.ui(
                      ForgeSize.body,
                      color: c.fg1,
                      weight: FontWeight.w700,
                    ).copyWith(
                      decoration: TextDecoration.underline,
                      decorationColor: c.fg1,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ligne d'état de la carte (W4) : l'exemple et « Effacer », ou le compte
/// d'une decklist collée.
class WebDecklistStatus extends StatelessWidget {
  const WebDecklistStatus({
    super.key,
    required this.text,
    required this.ok,
    this.onClear,
    this.clearKey,
    this.counts = false,
    this.roll,
  });

  final String text;
  final bool ok;

  /// FT-128 MA7 : une ligne de compte, dont les chiffres roulent quand
  /// [roll] est neuf.
  final bool counts;
  final MotionCue? roll;
  final VoidCallback? onClear;
  final Key? clearKey;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final clear = onClear;
    return Container(
      constraints: const BoxConstraints(minHeight: 36),
      padding: EdgeInsets.fromLTRB(14, 2, clear == null ? 14 : 6, 2),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.bd)),
      ),
      child: Row(
        spacing: 8,
        children: [
          Icon(
            ok ? ForgeIcons.checkCircle : ForgeIcons.alert,
            size: 16,
            color: ok ? c.ok : c.wa,
          ),
          Expanded(
            child: counts
                ? CountRoll(
                    text: text,
                    style: ForgeText.ui(ForgeSize.body, color: c.fg1),
                    cue: roll,
                  )
                : Text(text, style: ForgeText.ui(ForgeSize.body, color: c.fg1)),
          ),
          if (clear != null)
            WebLink(
              key: clearKey,
              label: AppStrings.of(context).webClearLabel,
              onPressed: clear,
            ),
        ],
      ),
    );
  }
}

class _DecklistCard extends StatefulWidget {
  const _DecklistCard({
    required this.text,
    required this.filled,
    required this.example,
    required this.countLine,
    required this.recognized,
    required this.onText,
    required this.onFile,
    required this.onPickFile,
    required this.onPreview,
    required this.onForge,
    this.focusNode,
    this.scale,
    this.onScale,
    this.showPreview = true,
    this.showStatus = true,
    this.onArchive,
    this.onCancelImport,
    this.deckImport,
    this.isWeb = true,
    this.roll,
    this.search,
    required this.searchState,
    required this.cardAdded,
    required this.thumbnailImage,
  });

  final CardSearchActions? search;
  final CardSearchState searchState;
  final CardAdded? cardAdded;
  final ThumbnailImage thumbnailImage;

  /// FT-128 MA7 : roulement des chiffres du compte.
  final MotionCue? roll;

  final void Function(String name, Uint8List bytes)? onArchive;
  final VoidCallback? onCancelImport;
  final DeckImportStatus? deckImport;
  final bool isWeb;

  final bool showStatus;

  final Scale? scale;
  final ValueChanged<Scale>? onScale;
  final bool showPreview;

  final String text;
  final bool filled;
  final bool example;
  final String countLine;
  final bool recognized;
  final FocusNode? focusNode;
  final ValueChanged<String> onText;
  final void Function(String name, String text) onFile;
  final VoidCallback onPickFile;
  final VoidCallback? onPreview;
  final VoidCallback? onForge;

  @override
  State<_DecklistCard> createState() => _DecklistCardState();
}

class _DecklistCardState extends State<_DecklistCard> {
  /// FT-121 (E3b) : un fichier survole la carte.
  bool _hover = false;

  /// FT-128 MA9 : le texte déposé apparaît dans le champ (P4).
  MotionCue? _dropped;

  Future<void> _onDragDone(DropDoneDetails details) async {
    setState(() => _hover = false);
    final file = details.files.firstOrNull;
    if (file == null) return;
    // FT-121 : un deck `.zip` se lit en octets, jamais en texte.
    if (widget.onArchive case final onArchive?
        when isDeckArchiveName(file.name)) {
      onArchive(file.name, await file.readAsBytes());
      return;
    }
    widget.onFile(file.name, await file.readAsString());
    if (mounted) setState(() => _dropped = MotionCue());
  }

  static const double _headerHeight = 42;

  @override
  Widget build(BuildContext context) {
    final search = widget.search;
    if (search == null) return _build(context, null);
    return CardSearchBlock(
      search: widget.searchState,
      actions: search,
      deck: widget.text,
      thumbnailImage: widget.thumbnailImage,
      // Sous l'en-tête et son filet du haut.
      listTop: _headerHeight + 1,
      builder: _build,
    );
  }

  /// [field] : le champ de recherche, dans l'en-tête (FT-140) ; `null` :
  /// l'en-tête sans recherche, mention de dépôt comprise.
  Widget _build(BuildContext context, Widget? field) {
    final c = ForgeColors.of(context);
    final widget = this.widget;
    final text = widget.text;
    final filled = widget.filled;
    final example = widget.example;
    final countLine = widget.countLine;
    final recognized = widget.recognized;
    final focusNode = widget.focusNode;
    final onText = widget.onText;
    final onPickFile = widget.onPickFile;
    final onPreview = widget.onPreview;
    final onForge = widget.onForge;
    final scale = widget.scale;
    final onScale = widget.onScale;
    final showPreview = widget.showPreview;
    final showStatus = widget.showStatus;
    final takesDecks = widget.onArchive != null;
    final ext = GameScope.copyOf(context).dropExtension;
    final mono = ForgeText.mono(ForgeSize.caption, color: c.fg3);
    final strings = AppStrings.of(context);
    final dropMention = [
      strings.webDropLead,
      ext,
      if (takesDecks) ...[strings.deckDropJoiner, deckDropExtension],
    ].join();
    final chooseFile = WebLink(
      key: ForgeKeys.webChooseFile,
      label: AppStrings.of(context).webChooseFileLabel,
      icon: ForgeIcons.fileUp,
      onPressed: onPickFile,
    );
    final header = Container(
      key: ForgeKeys.webDecklistHeader,
      height: _headerHeight,
      padding: const EdgeInsets.fromLTRB(14, 0, 6, 0),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.bd)),
      ),
      child: Row(
        spacing: field == null ? 8 : 10,
        children: [
          Text(
            AppStrings.of(context).webDecklistTitle,
            style: ForgeText.ui(
              ForgeSize.body,
              color: c.fg1,
              weight: FontWeight.w700,
            ),
          ),
          if (field == null) ...[
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: Text.rich(
                  TextSpan(
                    text: AppStrings.of(context).webDropLead,
                    children: [
                      // EN-007 : l'extension du jeu (« .ydk »).
                      TextSpan(text: ext, style: mono),
                      // FT-121 : « ou un deck .zip ».
                      if (takesDecks) ...[
                        TextSpan(text: AppStrings.of(context).deckDropJoiner),
                        TextSpan(text: deckDropExtension, style: mono),
                      ],
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                ),
              ),
            ),
            chooseFile,
          ] else ...[
            Expanded(child: field),
            // FT-140 (Q8) : la mention de dépôt ne tient plus à côté.
            Tooltip(message: dropMention, child: chooseFile),
          ],
        ],
      ),
    );

    final footer = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.bd)),
      ),
      // Faute de place, les deux actions passent sous « Essayer » (desktop :
      // sous l'échelle).
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 10,
        runSpacing: 10,
        children: [
          if (scale case final scale?)
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 10,
              children: [
                Text(
                  AppStrings.of(context).scaleLabel,
                  style: ForgeText.ui(ForgeSize.body, color: c.fg3),
                ),
                ScaleSegmented(
                  key: ForgeKeys.scaleSegmented,
                  selected: scale,
                  onChanged: onScale!,
                ),
              ],
            )
          else
            ForgeSecondaryButton(
              key: ForgeKeys.webTryExample,
              label: AppStrings.of(context).webTryExampleLabel,
              icon: ForgeIcons.sparkles,
              horizontalPadding: 14,
              onPressed: () =>
                  onText(GameScope.copyOf(context).exampleDecklist),
            ),
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 10,
            children: [
              if (showPreview)
                ForgeSecondaryButton(
                  key: ForgeKeys.previewButton,
                  label: AppStrings.of(context).changeArtworksLabel,
                  icon: ForgeIcons.image,
                  horizontalPadding: 14,
                  onPressed: onPreview,
                ),
              ForgePrimaryButton.flat(
                key: ForgeKeys.forgeButton,
                label: AppStrings.of(context).forgeLabel,
                icon: ForgeIcons.hammer,
                onPressed: onForge,
              ),
            ],
          ),
        ],
      ),
    );

    final deckImport = widget.deckImport;
    final card = KeyedSubtree(
      key: ForgeKeys.webDropTarget,
      child: DropTarget(
        onDragDone: _onDragDone,
        onDragEntered: (_) => setState(() => _hover = true),
        onDragExited: (_) => setState(() => _hover = false),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: c.sf,
            border: Border.all(color: c.fg1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              header,
              CueFade(
                cue: _dropped,
                child: WebDecklistField(
                  key: ForgeKeys.decklistField,
                  text: text,
                  height: 132,
                  focusNode: focusNode,
                  onChanged: onText,
                  highlight: widget.cardAdded?.line,
                ),
              ),
              if (deckImport case DeckImportReading(:final fileName))
                _ImportReading(
                  fileName: fileName,
                  onCancel: widget.onCancelImport,
                )
              else if (deckImport case final DeckImportFailed failed)
                _ImportError(failed: failed, isWeb: widget.isWeb)
              else if (!showStatus)
                const SizedBox.shrink()
              else if (filled &&
                  GameScope.maybeOf(context)?.detect(text) is! DeckFits?)
                DeckGameNotice(text: text, onClear: () => onText(''))
              else if (example)
                WebDecklistStatus(
                  key: ForgeKeys.webExampleStrip,
                  text: AppStrings.of(context).webExampleLoaded,
                  ok: true,
                  clearKey: ForgeKeys.webClearExample,
                  onClear: () => onText(''),
                )
              else if (filled)
                WebDecklistStatus(
                  key: ForgeKeys.webCountLine,
                  text: countLine,
                  ok: recognized,
                  counts: true,
                  roll: widget.roll,
                ),
              footer,
            ],
          ),
        ),
      ),
    );
    // FT-128 MA9 : le calque reste dans la pile pour pouvoir partir en
    // fondu ; hors survol, il n'y a rien dedans.
    return Stack(
      fit: StackFit.passthrough,
      children: [
        card,
        Positioned.fill(
          child: IgnorePointer(
            child: DropBreathe(
              hovering: _hover,
              builder: (context, contour) => _DropHover(
                extension: ext,
                takesDecks: takesDecks,
                contour: contour,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// FT-121 (E3b) : « Déposez le fichier pour l'ouvrir », fond `sf2`, filet de
/// 2. FT-128 MA9 (pivot E3b, Q4) : le filet passe à l'accent (« en
/// cours ») et respire en opacité ([contour]).
class _DropHover extends StatelessWidget {
  const _DropHover({
    required this.extension,
    required this.takesDecks,
    required this.contour,
  });

  final String extension;
  final bool takesDecks;

  /// Opacité du filet d'accent (respiration de MA9).
  final double contour;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(
          key: ForgeKeys.importDropHover,
          color: c.sf2,
          alignment: Alignment.center,
          // 16 + le filet de 2, posé par-dessus : même place qu'avant.
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              Icon(ForgeIcons.upload, size: 24, color: c.fg1),
              Text(
                AppStrings.of(context).dropHoverTitle,
                style: ForgeText.ui(
                  ForgeSize.title,
                  color: c.fg1,
                  weight: FontWeight.w700,
                ),
              ),
              if (takesDecks)
                Text(
                  AppStrings.of(context).dropHoverHint(extension),
                  textAlign: TextAlign.center,
                  style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                ),
            ],
          ),
        ),
        Opacity(
          key: HomeMotion.dropContour,
          opacity: contour,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: c.pr, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}

/// FT-121 (E5a) : « Lecture de deck.zip… », « Annuler », barre d'accent de
/// 3 en bas.
class _ImportReading extends StatelessWidget {
  const _ImportReading({required this.fileName, required this.onCancel});

  final String fileName;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      key: ForgeKeys.importReading,
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.bd)),
      ),
      child: Stack(
        children: [
          Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
            child: Row(
              spacing: 10,
              children: [
                Icon(ForgeIcons.pkg, size: 16, color: c.pr),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        AppStrings.of(context).importReadingTitle(fileName),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ForgeText.ui(
                          ForgeSize.body,
                          color: c.fg1,
                          weight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        AppStrings.of(context).importReadingDetail,
                        style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                      ),
                    ],
                  ),
                ),
                WebLink(
                  key: ForgeKeys.importCancel,
                  label: AppStrings.of(context).importCancelLabel,
                  onPressed: onCancel ?? () {},
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 3,
            child: LinearProgressIndicator(
              minHeight: 3,
              color: c.pr,
              backgroundColor: Colors.transparent,
            ),
          ),
        ],
      ),
    );
  }
}

/// FT-121 (E7a–E7c) : titre (desktop : avec le fichier), message, « Rien
/// n'a été modifié. » ; filet gauche 3 `er`.
class _ImportError extends StatelessWidget {
  const _ImportError({required this.failed, required this.isWeb});

  final DeckImportFailed failed;
  final bool isWeb;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final title = AppStrings.of(context).importErrorTitle(failed);
    final message =
        '${AppStrings.of(context).importErrorMessage(failed, isWeb: isWeb)} '
        '${AppStrings.of(context).nothingChanged}';
    final body = ForgeText.ui(ForgeSize.body, color: c.fg1);
    return Container(
      key: ForgeKeys.importError,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: c.sf,
        border: Border(
          top: BorderSide(color: c.bd),
          left: BorderSide(color: c.er, width: 3),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(ForgeIcons.alert, size: 16, color: c.er),
          ),
          Expanded(
            child: isWeb
                ? Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '$title. ',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        TextSpan(text: message),
                      ],
                    ),
                    style: body,
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 6,
                    children: [
                      Text(
                        '$title — ${failed.fileName}',
                        style: body.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(message, style: body),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
