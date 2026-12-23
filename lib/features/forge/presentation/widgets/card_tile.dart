import '../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_radius.dart';
import '../theme/forge_shadow.dart';
import '../theme/forge_text.dart';
import '../../domain/models/card_language.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/models/print_settings.dart';
import 'design_tiles.dart';
import 'forge_chip.dart';
import 'local_file_image.dart';
import 'skeleton.dart';
import 'zoom_button.dart';
import 'card_format_scope.dart';

typedef ThumbnailImage = ImageProvider Function(Uri url);

/// Vignettes de l'app : CDN Scryfall, ou fichier local pour un design de
/// Mes designs (FT-077, `file:`).
///
/// Une image de l'API (`api.scryfall.com/cards/<set>/<n>?format=image`, la
/// planche de l'accueil) envoie `Accept` et le User-Agent de l'app : sans
/// `Accept`, l'API répond 400 (le navigateur l'envoie, `NetworkImage` natif
/// non).
///
/// FT-118 : un hôte inscrit dans [thumbnailHosts] n'est jamais chargé par le
/// réseau ; son fournisseur lit un magasin d'images gardées.
ImageProvider cardThumbnail(Uri url) => url.isScheme('file')
    ? localFileImage(url.toFilePath())
    : thumbnailHosts[url.host]?.call(url) ??
          NetworkImage(
            url.toString(),
            headers: url.host == 'api.scryfall.com'
                ? scryfallImageHeaders
                : null,
          );

/// FT-118 : les hôtes dont les images ne s'affichent que depuis un magasin
/// local (YGOPRODeck interdit le chargement direct et demande de ne
/// télécharger chaque image qu'une fois). Les racines de composition y
/// inscrivent le fournisseur de chaque hôte gardé ; vide : rien ne change.
final Map<String, ThumbnailImage> thumbnailHosts = {};

/// En-têtes des images de l'API Scryfall (même User-Agent que
/// `HttpScryfallGateway`).
const Map<String, String> scryfallImageHeaders = {
  'Accept': 'image/*',
  'User-Agent': 'proxyforge/0.1 (usage perso, impression proxy)',
};

/// Branchements de la vue grande carte sur les tuiles (FT-084), fournis par
/// la page : face affichée, ⧉, loupe.
class TileZoomHooks {
  const TileZoomHooks({
    required this.flipped,
    required this.onFlip,
    required this.onZoom,
  });

  final Set<CardKey> flipped;
  final void Function(CardKey key) onFlip;
  final void Function(CardKey key) onZoom;

  /// Une vignette et pas de design manquant (même règle que
  /// `PreviewState.zoomStops`).
  static bool zoomable(PreviewCard card) =>
      card.thumbnailUrl != null && card.missingDesign == null;
}

/// Tuile de carte de l'Aperçu : image 63:88, badges quantité / double face,
/// nom, code, point « modifiée ». Filet `bd` de 1 px ; ouverte dans le
/// panneau des impressions : filet `pr` de 2 px (FT-091) ; survol : −2 px.
class CardTile extends StatefulWidget {
  const CardTile({
    super.key,
    required this.card,
    required this.thumbnailImage,
    required this.open,
    this.onTap,
    this.grouped = false,
    this.frameBadge = false,
    this.designCount = 0,
    this.onDropImage,
    this.preferredLanguage = CardLanguage.en,
    this.flipped = false,
    this.onFlip,
    this.onZoom,
    this.sidesMark,
  });

  /// FT-139 : exception de la carte au réglage du deck (« Avant seul »).
  final TwoSidedPrint? sidesMark;

  /// Verso affiché (FT-064, état partagé avec la vue grande carte depuis
  /// FT-084) ; [onFlip] : clic sur le badge ⧉.
  final bool flipped;
  final VoidCallback? onFlip;

  /// FT-084 : loupe au survol ; `null` : tuile non agrandissable.
  final VoidCallback? onZoom;

  /// FT-079 : sous une préférence non anglaise, un anglais choisi à la main
  /// porte « EN ».
  final CardLanguage preferredLanguage;

  /// FT-077 : designs de Mes designs proposés pour la carte (indicateur
  /// après le code) ; 0 : pas d'indicateur.
  final int designCount;

  /// FT-077 : dépôt d'une image sur la tuile (desktop) ; `null` : pas de
  /// cible.
  final ValueChanged<String>? onDropImage;

  final PreviewCard card;
  final ThumbnailImage thumbnailImage;
  final bool open;

  /// Tuile d'un groupe dans le cadre d'une carte répartie (FT-065) : pas de
  /// nom (le cadre le porte une fois), badge `×n` même à ×1.
  final bool grouped;

  /// Badge ⓘ « cadre non reconnu » (FT-063), sous 100 % d'illustration.
  final bool frameBadge;

  /// `null` : non cliquable (pas d'`oracle_id`) — infobulle.
  final VoidCallback? onTap;

  @override
  State<CardTile> createState() => _CardTileState();
}

class _CardTileState extends State<CardTile> {
  bool _hover = false;

  void _setHover(bool hover) => setState(() => _hover = hover);

  /// FT-079 : code langue après le code — `FR` ; `EN` ambre si la carte est
  /// retombée en anglais ; `EN` neutre si l'anglais est choisi à la main
  /// sous une autre préférence ; rien sinon.
  Widget? _languageMarker(PreviewCard card) {
    if (card.design != null || card.isFullyMpc) return null;
    final key = ForgeKeys.cardLanguage(card.key);
    if (card.fallback) {
      return LanguageTag(
        tagKey: key,
        tag: CardLanguage.en.tag,
        warn: true,
        tooltip: AppStrings.of(context).fallbackTooltip(
          card.explicitLang ?? widget.preferredLanguage,
          card.code,
        ),
      );
    }
    if (card.lang != CardLanguage.en) {
      return LanguageTag(tagKey: key, tag: card.lang.tag);
    }
    if (card.explicitLang == CardLanguage.en &&
        widget.preferredLanguage != CardLanguage.en) {
      return LanguageTag(tagKey: key, tag: CardLanguage.en.tag);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final card = widget.card;
    final clickable = widget.onTap != null;
    final backUrl = card.backThumbnailUrl;
    final flipped = widget.flipped && backUrl != null;
    final shown = flipped ? backUrl : card.thumbnailUrl;
    final onZoom = widget.onZoom;
    final lowResBadge = card.lowRes && card.design == null;

    Widget tile = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          transform: Matrix4.translationValues(
            0,
            _hover && clickable ? -2 : 0,
            0,
          ),
          // FT-098 : pas de filet au repos ; carte ouverte : filet 2 `pr` à
          // 2 px autour de l'image (la mise en page ne bouge pas).
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // FT-099 (M5) : image perso manquante, tirets `wa` à 2 px.
              if (card.missingDesign != null)
                Positioned(
                  left: -3,
                  top: -3,
                  right: -3,
                  bottom: -3,
                  child: CustomPaint(
                    foregroundPainter: DashedBorder(color: c.wa),
                  ),
                ),
              if (widget.open)
                Positioned(
                  left: -4,
                  top: -4,
                  right: -4,
                  bottom: -4,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: c.pr, width: 2),
                      borderRadius: BorderRadius.circular(ForgeRadius.card),
                    ),
                  ),
                ),
              ClipRRect(
                borderRadius: BorderRadius.circular(ForgeRadius.card),
                child: AspectRatio(
                  aspectRatio: CardFormatScope.of(context).aspectRatio,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(color: c.sf2),
                      if (shown case final url? when card.missingDesign == null)
                        Image(
                          image: widget.thumbnailImage(url),
                          fit: BoxFit.cover,
                          frameBuilder: (context, child, frame, wasSync) =>
                              frame == null && !wasSync
                              ? const SkeletonBox(radius: ForgeRadius.none)
                              : child,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      if (card.missingDesign != null) const MissingDesignFace(),
                      // FT-079 : image Scryfall basse définition.
                      if (lowResBadge)
                        Positioned(
                          right: 6,
                          bottom: 6,
                          child: LowResBadge(
                            key: ForgeKeys.cardLowRes(card.key),
                            language: card.lang,
                          ),
                        ),
                      // FT-139 : le repère d'une exception pousse ⓘ vers la
                      // droite et cède devant ×N.
                      TileBadges(
                        leading: [
                          if (card.dfc && backUrl == null)
                            Padding(
                              padding: const EdgeInsets.all(6),
                              child: DfcBadge(sides: widget.sidesMark),
                            ),
                          if (card.dfc && backUrl != null)
                            // FT-029 : cible élargie jusqu'au coin de la tuile.
                            FlipBadgeButton(
                              key: ForgeKeys.cardFlip(card.key),
                              flipped: flipped,
                              sides: widget.sidesMark,
                              onTap: widget.onFlip ?? () {},
                            ),
                        ],
                        frame: widget.frameBadge
                            ? _FrameBadge(
                                key: ForgeKeys.cardFrameBadge(card.key),
                              )
                            : null,
                        qty: card.qty > 1 || widget.grouped
                            ? QtyBadge(
                                key: ForgeKeys.cardQty(card.key),
                                qty: card.qty,
                              )
                            : null,
                      ),
                      // FT-084 : loupe au survol, à gauche du badge basse déf.
                      // s'il est là.
                      if (onZoom != null && _hover)
                        Positioned(
                          right: lowResBadge ? 34 : 3,
                          bottom: 3,
                          child: ZoomButton(
                            key: ForgeKeys.cardZoom(card.key),
                            onPressed: onZoom,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!widget.grouped)
          Text(
            card.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ForgeText.ui(ForgeSize.body, color: c.fg1),
          ),
        // FT-098 (P2) : dans une carte répartie, ni nom ni code : la légende
        // du cadre les porte.
        if (!widget.grouped)
          Transform.translate(
            offset: const Offset(0, -4),
            child: Row(
              spacing: 6,
              children: [
                // FT-077 : un design remplace le code par « Perso · nom » ;
                // FT-099 (M4, M5) : puces de la charte.
                if (card.missingDesign != null)
                  Flexible(
                    child: ForgeChip(
                      AppStrings.of(context).missingDesignTitle,
                      tone: ForgeChipTone.warn,
                      icon: ForgeIcons.alert,
                    ),
                  )
                else if (card.design case final design?) ...[
                  ForgeChip(
                    AppStrings.of(context).persoLabel,
                    tone: ForgeChipTone.inv,
                  ),
                  Flexible(
                    child: Text(
                      design.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                    ),
                  ),
                ] else
                  Flexible(
                    child: Text(
                      card.mpcLabel ?? card.code,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
                    ),
                  ),
                ?_languageMarker(card),
                if (card.modified) const ModifiedDot(),
                if (widget.designCount > 0)
                  DesignCountBadge(
                    key: ForgeKeys.designCount(card.key),
                    count: widget.designCount,
                  ),
              ],
            ),
          ),
      ],
    );

    tile = MouseRegion(
      cursor: clickable ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => _setHover(true),
      onExit: (_) => _setHover(false),
      child: GestureDetector(onTap: widget.onTap, child: tile),
    );
    if (widget.onDropImage case final onImage?) {
      tile = DesignDropTarget(
        dropKey: ForgeKeys.cardDrop(card.key),
        onImage: onImage,
        overlay: (context) =>
            TileDropOverlay(AppStrings.of(context).dropOnTileLabel(card.name)),
        child: tile,
      );
    }
    if (!clickable) {
      tile = Tooltip(
        message: AppStrings.of(context).noOtherPrintingsTooltip,
        decoration: BoxDecoration(
          color: c.tip,
          boxShadow: ForgeShadow.ofColors(ForgeColors.of(context)),
        ),
        textStyle: ForgeText.ui(ForgeSize.caption, color: c.tipFg),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: tile,
      );
    }
    return tile;
  }
}

/// Badge `×n` (FT-098, A1) : pilule de 18, encre sur papier, mono 12.
class QtyBadge extends StatelessWidget {
  const QtyBadge({super.key, required this.qty});

  final int qty;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      height: 18,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      decoration: BoxDecoration(
        color: c.ink,
        borderRadius: BorderRadius.circular(ForgeRadius.pill),
      ),
      child: Text(
        '×$qty',
        style: ForgeText.mono(
          ForgeSize.caption,
          color: c.paper,
          weight: FontWeight.w500,
        ).copyWith(height: 1),
      ),
    );
  }
}

/// Badge double face, 22×22, haut-gauche, papier (FT-098). [flipped]
/// (FT-064) : le verso est affiché — fond `ink`, icône `paper`.
/// [sides] (FT-139) : la carte fait exception, le mot suit le pictogramme
/// (« Avant seul »).
class DfcBadge extends StatelessWidget {
  const DfcBadge({super.key, this.flipped = false, this.sides});

  final bool flipped;
  final TwoSidedPrint? sides;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final ink = flipped ? c.paper : c.ink;
    final icon = Icon(ForgeIcons.dfc, size: 13, color: ink);
    final mark = sides;
    if (mark == null) {
      return Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: flipped ? c.ink : c.paper),
        child: icon,
      );
    }
    return Container(
      height: 22,
      padding: const EdgeInsets.only(left: 4, right: 7),
      decoration: BoxDecoration(color: flipped ? c.ink : c.paper),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          icon,
          Flexible(
            child: Text(
              AppStrings.of(context).sidesMark(mark),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ForgeText.ui(
                ForgeSize.caption,
                color: ink,
                weight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Badge ⧉ cliquable de la tuile (FT-064), avec son infobulle ; la marge de
/// 6 px fait partie de la cible.
/// Badge ⧉ cliquable (FT-064), cible élargie de 6 px ; FT-122 : aussi sur
/// chaque exemplaire de l’éventail.
class FlipBadgeButton extends StatelessWidget {
  const FlipBadgeButton({
    super.key,
    required this.flipped,
    required this.onTap,
    this.sides,
    this.margin = 6,
  });

  final bool flipped;
  final VoidCallback onTap;

  /// FT-139 : exception de la carte, écrite après le pictogramme.
  final TwoSidedPrint? sides;

  /// Marge cliquable (8 au téléphone).
  final double margin;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Tooltip(
      message: AppStrings.of(context).dfcFlipLabel(flipped: flipped),
      decoration: BoxDecoration(color: c.tip),
      textStyle: ForgeText.ui(ForgeSize.caption, color: c.tipFg),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            // Avec le mot, la marge de droite laisse la place à ×N.
            padding: EdgeInsets.fromLTRB(
              margin,
              margin,
              sides == null ? margin : 2,
              margin,
            ),
            child: DfcBadge(flipped: flipped, sides: sides),
          ),
        ),
      ),
    );
  }
}

/// Badge ⓘ 22×22 (FT-063) : cadre non reconnu, la carte est upscalée en
/// entier ; même habillage que le badge ⧉.
class _FrameBadge extends StatelessWidget {
  const _FrameBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Tooltip(
      message: AppStrings.of(context).unknownFrameTooltip,
      decoration: BoxDecoration(color: c.tip),
      textStyle: ForgeText.ui(ForgeSize.caption, color: c.tipFg),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      child: Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: c.sf,
          border: Border.all(color: c.bd),
        ),
        child: Icon(ForgeIcons.info, size: 13, color: c.fg1),
      ),
    );
  }
}

/// Le haut d'une tuile : pictogramme ou repère à gauche, ⓘ à sa suite, ×N à
/// droite (FT-139). Le mot du repère cède le premier (« … »).
class TileBadges extends StatelessWidget {
  const TileBadges({super.key, required this.leading, this.frame, this.qty});

  final List<Widget> leading;
  final Widget? frame;
  final Widget? qty;

  @override
  Widget build(BuildContext context) => Positioned(
    top: 0,
    left: 0,
    right: 0,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final w in leading) Flexible(child: w),
              if (frame case final w?)
                Padding(
                  padding: EdgeInsets.only(
                    top: 6,
                    left: leading.isEmpty ? 6 : 0,
                  ),
                  child: w,
                ),
            ],
          ),
        ),
        if (qty case final w?)
          Padding(padding: const EdgeInsets.only(top: 6, right: 6), child: w),
      ],
    ),
  );
}

/// Carré `fg1` 6 px (FT-098) : une autre impression a été choisie.
class ModifiedDot extends StatelessWidget {
  const ModifiedDot({super.key});

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(color: c.fg1),
    );
  }
}

/// Indicateur de designs disponibles (FT-077, maquette A6) : icône Mes
/// designs + nombre mono, infobulle.
class DesignCountBadge extends StatelessWidget {
  const DesignCountBadge({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Tooltip(
      message: AppStrings.of(context).designCountTooltip(count),
      decoration: BoxDecoration(color: c.tip),
      textStyle: ForgeText.ui(ForgeSize.caption, color: c.tipFg),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 3,
        children: [
          Icon(ForgeIcons.images, size: 13, color: c.fg1),
          Text(
            '$count',
            style: ForgeText.mono(ForgeSize.caption, color: c.fg1),
          ),
        ],
      ),
    );
  }
}

/// Image perso manquante (FT-099, M5) : la carte vide, icône image barrée
/// `wa` au centre ; les tirets `wa` et la puce sont posés par la tuile.
class MissingDesignFace extends StatelessWidget {
  const MissingDesignFace({super.key});

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Center(child: Icon(ForgeIcons.imageOff, size: 22, color: c.wa));
  }
}

/// Voile « Déposer pour … » pendant le survol d'un fichier (maquette A1b) ;
/// FT-113 : aussi sur la tuile de jeton.
class TileDropOverlay extends StatelessWidget {
  const TileDropOverlay(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: c.sf2,
        border: Border.all(color: c.fg1, width: 2),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Icon(ForgeIcons.upload, size: 20, color: c.fg1),
          Text(
            label,
            textAlign: TextAlign.center,
            style: ForgeText.ui(
              ForgeSize.body,
              color: c.fg1,
              weight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Code langue de la tuile (FT-079, maquette H) : mono 12 ; `warn` : fond
/// `wabg`, texte `wa` (repli en anglais), avec infobulle.
/// Puce de langue (FT-098) : « FR » sur `sf2`, ou « EN » `wa` (repli).
/// Publique pour la tuile mobile (FT-102).
class LanguageTag extends StatelessWidget {
  const LanguageTag({
    super.key,
    required this.tagKey,
    required this.tag,
    this.warn = false,
    this.tooltip,
  });

  final Key tagKey;
  final String tag;
  final bool warn;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    // FT-098 : puce `.chip` (fond `sf2`) ; repli en anglais : puce `.chip.wa`
    // (filet et texte `wa`, icône alerte).
    final Widget label = Container(
      key: tagKey,
      height: 18,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: warn ? null : c.sf2,
        border: warn ? Border.all(color: c.wa) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          if (warn) Icon(ForgeIcons.alert, size: 12, color: c.wa),
          Text(
            tag,
            style: ForgeText.mono(
              ForgeSize.caption,
              color: warn ? c.wa : c.fg1,
            ).copyWith(height: 1),
          ),
        ],
      ),
    );
    final tip = tooltip;
    if (tip == null) return label;
    return Tooltip(
      message: tip,
      decoration: BoxDecoration(color: c.tip),
      textStyle: ForgeText.ui(ForgeSize.caption, color: c.tipFg),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      child: label,
    );
  }
}

/// Badge basse définition (FT-079, maquette H) : 22 × 22, contour `wa`,
/// infobulle ; jamais bloquant. Public pour la vue grande carte (FT-084).
class LowResBadge extends StatelessWidget {
  const LowResBadge({super.key, required this.language});

  final CardLanguage language;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Tooltip(
      message: AppStrings.of(context).lowResTooltip(language),
      decoration: BoxDecoration(color: c.tip),
      textStyle: ForgeText.ui(ForgeSize.caption, color: c.tipFg),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      child: Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: c.sf,
          border: Border.all(color: c.wa),
        ),
        child: Icon(ForgeIcons.imageOff, size: 13, color: c.wa),
      ),
    );
  }
}
