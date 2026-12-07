import 'dart:io';

import 'package:flutter/material.dart';

import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import '../../domain/models/card_language.dart';
import '../../domain/models/deck_entry.dart';
import 'design_tiles.dart';
import 'skeleton.dart';
import 'zoom_button.dart';
import '../zoom_shortcuts.dart';

typedef ThumbnailImage = ImageProvider Function(Uri url);

/// Vignettes de l'app : CDN Scryfall, ou fichier local pour un design de
/// Mes designs (FT-077, `file:`).
ImageProvider cardThumbnail(Uri url) => url.isScheme('file')
    ? FileImage(File(url.toFilePath()))
    : NetworkImage(url.toString());

/// Branchements de la vue grande carte sur les tuiles (FT-084), fournis par
/// la page : face affichée, ⧉, loupe, survol, nœuds de focus.
class TileZoomHooks {
  const TileZoomHooks({
    required this.flipped,
    required this.onFlip,
    required this.onZoom,
    required this.onHover,
    required this.onSpace,
    required this.focusNodeFor,
  });

  final Set<CardKey> flipped;
  final void Function(CardKey key) onFlip;
  final void Function(CardKey key) onZoom;
  final void Function(CardKey key, bool hover) onHover;

  /// Espace sur la tuile focalisée : la page choisit (survolée d'abord).
  final void Function(CardKey key) onSpace;
  final FocusNode Function(CardKey key) focusNodeFor;

  /// Une vignette et pas de design manquant (même règle que
  /// `PreviewState.zoomStops`).
  static bool zoomable(PreviewCard card) =>
      card.thumbnailUrl != null && card.missingDesign == null;
}

/// Tuile de carte de l'Aperçu : image 63:88, badges quantité / double face,
/// nom, code, point « modifiée ». Survol : anneau `pr` + ombre + −2 px.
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
    this.onHover,
    this.onSpace,
    this.focusNode,
  });

  /// Verso affiché (FT-064, état partagé avec la vue grande carte depuis
  /// FT-084) ; [onFlip] : clic sur le badge ⧉.
  final bool flipped;
  final VoidCallback? onFlip;

  /// FT-084 : loupe (survol ou focus clavier) ; `null` : tuile non
  /// agrandissable.
  final VoidCallback? onZoom;

  /// FT-084 : Espace sur la tuile focalisée. La page ouvre la tuile ou
  /// l'impression **survolée** d'abord, cette tuile sinon ; `null` : [onZoom].
  final VoidCallback? onSpace;

  /// FT-084 : survol, remonté à la page pour Espace.
  final ValueChanged<bool>? onHover;

  /// FT-084 : nœud de focus fourni par la page (retour du focus à la
  /// fermeture de la vue).
  final FocusNode? focusNode;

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

class _ZoomIntent extends Intent {
  const _ZoomIntent();
}

class _CardTileState extends State<CardTile> {
  bool _hover = false;

  /// Focus visible (clavier) : anneau et loupe ; pas après un clic.
  bool _focused = false;

  void _setHover(bool hover) {
    setState(() => _hover = hover);
    widget.onHover?.call(hover);
  }

  @override
  void dispose() {
    // `MouseRegion.onExit` ne part pas quand la tuile disparaît sous le
    // pointeur : la page ne doit pas garder un survol périmé.
    if (_hover) widget.onHover?.call(false);
    super.dispose();
  }

  /// FT-079 : code langue après le code — `FR` ; `EN` ambre si la carte est
  /// retombée en anglais ; `EN` neutre si l'anglais est choisi à la main
  /// sous une autre préférence ; rien sinon.
  Widget? _languageMarker(PreviewCard card) {
    if (card.design != null) return null;
    final key = ForgeKeys.cardLanguage(card.key);
    if (card.fallback) {
      return _LanguageTag(
        key: key,
        tag: CardLanguage.en.tag,
        warn: true,
        tooltip: fallbackTooltip(
          card.explicitLang ?? widget.preferredLanguage,
          card.code,
        ),
      );
    }
    if (card.lang != CardLanguage.en) {
      return _LanguageTag(key: key, tag: card.lang.tag);
    }
    if (card.explicitLang == CardLanguage.en &&
        widget.preferredLanguage != CardLanguage.en) {
      return _LanguageTag(key: key, tag: CardLanguage.en.tag);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final card = widget.card;
    final clickable = widget.onTap != null;
    final ring = widget.open || (_hover && clickable);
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
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              // FT-084 : focus clavier, anneau `sf` 2 px puis `pr` 2 px.
              if (_focused) ...[
                BoxShadow(color: c.pr, spreadRadius: 4),
                BoxShadow(color: c.sf, spreadRadius: 2),
              ] else
                BoxShadow(
                  color: ring ? c.pr : c.hl,
                  spreadRadius: ring ? 2 : 1,
                ),
              if (_hover && clickable && !widget.open)
                const BoxShadow(
                  color: Color(0x2E191E25),
                  blurRadius: 14,
                  offset: Offset(0, 6),
                ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: AspectRatio(
              aspectRatio: 63 / 88,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: c.hl),
                  if (shown case final url?)
                    Image(
                      image: widget.thumbnailImage(url),
                      fit: BoxFit.cover,
                      frameBuilder: (context, child, frame, wasSync) =>
                          frame == null && !wasSync
                          ? const SkeletonBox(radius: 0)
                          : child,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  if (card.missingDesign != null) const _MissingDesign(),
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
                  if (card.qty > 1 || widget.grouped)
                    Positioned(top: 6, right: 6, child: _QtyBadge(card.qty)),
                  if (card.dfc && backUrl == null)
                    const Positioned(top: 6, left: 6, child: DfcBadge()),
                  if (widget.frameBadge)
                    Positioned(
                      top: 6,
                      left: card.dfc ? 34 : 6,
                      child: _FrameBadge(
                        key: ForgeKeys.cardFrameBadge(card.key),
                      ),
                    ),
                  if (card.dfc && backUrl != null)
                    // FT-029 : cible élargie jusqu'au coin de la tuile.
                    Positioned(
                      top: 0,
                      left: 0,
                      child: _FlipButton(
                        key: ForgeKeys.cardFlip(card.key),
                        flipped: flipped,
                        onTap: widget.onFlip ?? () {},
                      ),
                    ),
                  // FT-084 : loupe au survol ou au focus, à gauche du badge
                  // basse déf. s'il est là.
                  if (onZoom != null && (_hover || _focused))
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
        ),
        if (!widget.grouped)
          Text(
            card.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ForgeText.ui(13, color: c.fg1, weight: FontWeight.w500),
          ),
        Transform.translate(
          offset: const Offset(0, -3),
          child: Row(
            spacing: 6,
            children: [
              // FT-077 : un design remplace le code par « Perso · nom ».
              if (card.design case final design?) ...[
                const PersoLabel(),
                Flexible(
                  child: Text(
                    design.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(12, color: c.fg3),
                  ),
                ),
              ] else
                Flexible(
                  child: Text(
                    card.code,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.mono(12, color: c.fg3),
                  ),
                ),
              ?_languageMarker(card),
              if (card.modified) const ModifiedDot(),
              if (widget.designCount > 0)
                _DesignCount(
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
    // FT-084 : un arrêt de Tab par tuile ; Entrée = clic, Espace = vue.
    tile = FocusableActionDetector(
      focusNode: widget.focusNode,
      enabled: clickable || onZoom != null,
      mouseCursor: MouseCursor.defer,
      onShowFocusHighlight: (f) => setState(() => _focused = f),
      shortcuts: const {
        zoomSpace: _ZoomIntent(),
        ZoomSpaceRepeat(): DoNothingAndStopPropagationIntent(),
      },
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) => widget.onTap?.call(),
        ),
        _ZoomIntent: CallbackAction<_ZoomIntent>(
          onInvoke: (_) => (widget.onSpace ?? onZoom)?.call(),
        ),
      },
      child: tile,
    );
    if (widget.onDropImage case final onImage?) {
      tile = DesignDropTarget(
        dropKey: ForgeKeys.cardDrop(card.key),
        onImage: onImage,
        overlay: (context) => _DropOverlay(dropOnTileLabel(card.name)),
        child: tile,
      );
    }
    if (!clickable) {
      tile = Tooltip(
        message: "Pas d'autres impressions connues",
        decoration: BoxDecoration(
          color: c.tip,
          borderRadius: BorderRadius.circular(6),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33191E25),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        textStyle: ForgeText.ui(12, color: c.tipFg),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: tile,
      );
    }
    return tile;
  }
}

class _QtyBadge extends StatelessWidget {
  const _QtyBadge(this.qty);

  final int qty;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: c.sf,
        border: Border.all(color: c.hl),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '×$qty',
        style: ForgeText.mono(12, color: c.fg1, weight: FontWeight.w500),
      ),
    );
  }
}

/// Badge double face, 22×22, haut-gauche. [flipped] (FT-064) : le verso est
/// affiché — fond `pr`, icône blanche.
class DfcBadge extends StatelessWidget {
  const DfcBadge({super.key, this.flipped = false});

  final bool flipped;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: flipped ? c.pr : c.sf,
        border: Border.all(color: flipped ? c.pr : c.hl),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Icon(
        ForgeIcons.dfc,
        size: 13,
        color: flipped ? Colors.white : c.fg1,
      ),
    );
  }
}

/// Badge ⧉ cliquable de la tuile (FT-064), avec son infobulle ; la marge de
/// 6 px fait partie de la cible.
class _FlipButton extends StatelessWidget {
  const _FlipButton({super.key, required this.flipped, required this.onTap});

  final bool flipped;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Tooltip(
      message: dfcFlipLabel(flipped: flipped),
      decoration: BoxDecoration(
        color: c.tip,
        borderRadius: BorderRadius.circular(6),
      ),
      textStyle: ForgeText.ui(12, color: c.tipFg),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: DfcBadge(flipped: flipped),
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
      message: unknownFrameTooltip,
      decoration: BoxDecoration(
        color: c.tip,
        borderRadius: BorderRadius.circular(6),
      ),
      textStyle: ForgeText.ui(12, color: c.tipFg),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      child: Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: c.sf,
          border: Border.all(color: c.hl),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(ForgeIcons.info, size: 13, color: c.fg1),
      ),
    );
  }
}

/// Point `pr` 6 px : une autre impression a été choisie.
class ModifiedDot extends StatelessWidget {
  const ModifiedDot({super.key});

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(color: c.pr, shape: BoxShape.circle),
    );
  }
}

/// Indicateur de designs disponibles (FT-077, maquette A6) : icône Mes
/// designs + nombre mono, infobulle.
class _DesignCount extends StatelessWidget {
  const _DesignCount({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Tooltip(
      message: designCountTooltip(count),
      decoration: BoxDecoration(
        color: c.tip,
        borderRadius: BorderRadius.circular(6),
      ),
      textStyle: ForgeText.ui(12, color: c.tipFg),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 3,
        children: [
          Icon(ForgeIcons.images, size: 13, color: c.prt),
          Text('$count', style: ForgeText.mono(12, color: c.prt)),
        ],
      ),
    );
  }
}

/// Image perso manquante (FT-077, maquette D2) : voile sur la vignette
/// Scryfall, la tuile redemande son image.
class _MissingDesign extends StatelessWidget {
  const _MissingDesign();

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Positioned.fill(
      child: Container(
        color: c.sf.withValues(alpha: .88),
        padding: const EdgeInsets.all(10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 6,
          children: [
            Icon(ForgeIcons.imageOff, size: 20, color: c.wa),
            Text(
              missingDesignTitle,
              textAlign: TextAlign.center,
              style: ForgeText.ui(13, color: c.fg1, weight: FontWeight.w500),
            ),
            Text(
              missingDesignHint,
              textAlign: TextAlign.center,
              style: ForgeText.ui(12, color: c.fg3),
            ),
          ],
        ),
      ),
    );
  }
}

/// Voile « Déposer pour … » pendant le survol d'un fichier (maquette A1b).
class _DropOverlay extends StatelessWidget {
  const _DropOverlay(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: c.prbg,
        border: Border.all(color: c.pr, width: 2),
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Icon(ForgeIcons.upload, size: 20, color: c.prt),
          Text(
            label,
            textAlign: TextAlign.center,
            style: ForgeText.ui(13, color: c.prt, weight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

/// Code langue de la tuile (FT-079, maquette H) : mono 12 ; `warn` : fond
/// `wabg`, texte `wa` (repli en anglais), avec infobulle.
class _LanguageTag extends StatelessWidget {
  const _LanguageTag({
    super.key,
    required this.tag,
    this.warn = false,
    this.tooltip,
  });

  final String tag;
  final bool warn;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final text = Text(
      tag,
      style: ForgeText.mono(
        12,
        color: warn ? c.wa : c.fg2,
        weight: FontWeight.w500,
      ),
    );
    final Widget label = warn
        ? Container(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: c.wabg,
              borderRadius: BorderRadius.circular(4),
            ),
            child: text,
          )
        : text;
    final tip = tooltip;
    if (tip == null) return label;
    return Tooltip(
      message: tip,
      decoration: BoxDecoration(
        color: c.tip,
        borderRadius: BorderRadius.circular(6),
      ),
      textStyle: ForgeText.ui(12, color: c.tipFg),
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
      message: lowResTooltip(language),
      decoration: BoxDecoration(
        color: c.tip,
        borderRadius: BorderRadius.circular(6),
      ),
      textStyle: ForgeText.ui(12, color: c.tipFg),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      child: Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: c.sf,
          border: Border.all(color: c.wa),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(ForgeIcons.imageOff, size: 13, color: c.wa),
      ),
    );
  }
}
