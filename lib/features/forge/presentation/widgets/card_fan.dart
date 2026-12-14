import 'dart:async';

import 'package:flutter/material.dart';

import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_radius.dart';
import '../theme/forge_text.dart';
import 'card_format_scope.dart';
import 'card_tile.dart';
import 'design_tiles.dart';
import 'forge_chip.dart';
import '../theme/forge_icons.dart';
import 'skeleton.dart';
import 'zoom_button.dart';

/// Éventail des exemplaires d'une carte (FT-122, maquette
/// `refs/choix-des-arts/`, A, B, C, K) : les tuiles se chevauchent de
/// gauche à droite, décalées de [offset] ; l'exemplaire ouvert est soulevé
/// de 10 px et cerné de 2 px accent. Un segment d'éventail passé à la ligne
/// est un [CardFan] de plus, avec [start] le numéro de son premier
/// exemplaire.
class CardFan extends StatefulWidget {
  const CardFan({
    super.key,
    required this.groupId,
    required this.name,
    required this.copies,
    required this.start,
    required this.total,
    required this.tileWidth,
    required this.offset,
    required this.thumbnailImage,
    required this.legend,
    this.openIndex,
    this.modified = false,
    this.badge = true,
    this.caption = true,
    this.flashToken,
    this.isFlipped,
    this.onOpen,
    this.onFlip,
    this.onZoom,
    this.onDropImage,
    this.revealLimit,
    this.designCount = 0,
  });

  /// FT-077 : designs de Mes designs proposés pour la carte (indicateur
  /// après la légende) ; 0 : pas d'indicateur.
  final int designCount;

  /// Ordonnée globale du haut du panneau : à l'ouverture d'un exemplaire
  /// de ce segment, la grille défile pour montrer l'éventail (son haut en
  /// haut de la zone visible s'il ne tient pas en entier).
  final double Function()? revealLimit;

  final String groupId;
  final String name;

  /// Le groupe porté par chaque exemplaire du segment, dans l'ordre.
  final List<PreviewCard> copies;

  /// Numéro (à partir de 0) du premier exemplaire du segment.
  final int start;

  /// Nombre d'exemplaires de la carte (badge `×N`).
  final int total;
  final double tileWidth;
  final double offset;
  final ThumbnailImage thumbnailImage;

  /// « 11 exemplaires · OTJ 272 », « 4 × BLB 262 · 3 × DSK 272 · … ».
  final String legend;

  /// Exemplaire ouvert (numéro dans la carte), s'il est dans ce segment.
  final int? openIndex;
  final bool modified;

  /// Badge `×N` (premier segment) ; nom et légende (dernier segment).
  final bool badge;
  final bool caption;

  /// Change à chaque « Appliquer aux N » sur cette carte : tous les
  /// exemplaires sont cernés 300 ms.
  final Object? flashToken;

  final bool Function(int index)? isFlipped;
  final void Function(int index)? onOpen;
  final void Function(int index)? onFlip;

  /// Loupe sur la dernière tuile (écart 4 validé) ; `null` : pas de loupe.
  final VoidCallback? onZoom;
  final void Function(int index, String path)? onDropImage;

  /// Durée du contour après « Appliquer aux N ».
  static const Duration flash = Duration(milliseconds: 300);

  /// Soulèvement de l'exemplaire ouvert.
  static const double lift = 10;

  @override
  State<CardFan> createState() => _CardFanState();
}

class _CardFanState extends State<CardFan> {
  bool _flash = false;
  bool _hover = false;
  Timer? _timer;

  bool _holds(int? index) =>
      index != null &&
      index >= widget.start &&
      index < widget.start + widget.copies.length;

  void _reveal() {
    if (!mounted) return;
    final scrollable = Scrollable.maybeOf(context);
    final box = context.findRenderObject();
    final viewport = scrollable?.context.findRenderObject();
    if (scrollable == null || box is! RenderBox || viewport is! RenderBox) {
      return;
    }
    final viewTop = viewport.localToGlobal(Offset.zero).dy;
    final top = box.localToGlobal(Offset.zero).dy - CardFan.lift - 6;
    final bottom = box.localToGlobal(Offset(0, box.size.height)).dy;
    final limit = widget.revealLimit?.call() ?? viewTop + viewport.size.height;
    if (top >= viewTop && bottom <= limit) return;
    final position = scrollable.position;
    final target = (position.pixels + top - viewTop).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (target == position.pixels) return;
    position.animateTo(
      target,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  @override
  void didUpdateWidget(CardFan old) {
    super.didUpdateWidget(old);
    if (_holds(widget.openIndex) && widget.openIndex != old.openIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
    }
    final token = widget.flashToken;
    if (token != null && !identical(token, old.flashToken)) {
      _timer?.cancel();
      setState(() => _flash = true);
      _timer = Timer(CardFan.flash, () {
        if (mounted) setState(() => _flash = false);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final w = widget;
    final ratio = CardFormatScope.of(context).aspectRatio;
    final tileHeight = w.tileWidth / ratio;
    final n = w.copies.length;
    final width = w.tileWidth + w.offset * (n - 1);
    final last = n - 1;

    Widget tile(int i) {
      final card = w.copies[i];
      final index = w.start + i;
      final open = w.openIndex == index;
      final backUrl = card.backThumbnailUrl;
      final flipped = backUrl != null && (w.isFlipped?.call(index) ?? false);
      final shown = flipped ? backUrl : card.thumbnailUrl;
      final outline = open || _flash;
      Widget image = ClipRRect(
        borderRadius: BorderRadius.circular(ForgeRadius.card),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: c.sf2),
            if (card.missingDesign != null) const MissingDesignFace(),
            if (shown case final url? when card.missingDesign == null)
              Image(
                image: w.thumbnailImage(url),
                fit: BoxFit.cover,
                frameBuilder: (context, child, frame, wasSync) =>
                    frame == null && !wasSync
                    ? const SkeletonBox(radius: ForgeRadius.none)
                    : child,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            if (card.dfc && backUrl == null)
              const Positioned(top: 6, left: 6, child: DfcBadge()),
            if (card.dfc && backUrl != null)
              Positioned(
                top: 0,
                left: 0,
                child: FlipBadgeButton(
                  key: ForgeKeys.copyFlip(w.groupId, index),
                  flipped: flipped,
                  onTap: () => w.onFlip?.call(index),
                ),
              ),
            if (i == last && w.badge)
              Positioned(
                top: 6,
                right: 6,
                child: QtyBadge(key: ForgeKeys.cardQty(card.key), qty: w.total),
              ),
            if (i == last && _hover && w.onZoom != null)
              Positioned(
                right: 3,
                bottom: 3,
                child: ZoomButton(
                  key: ForgeKeys.cardZoom(card.key),
                  onPressed: w.onZoom!,
                ),
              ),
          ],
        ),
      );
      Widget body = Semantics(
        button: true,
        label: '${w.name}, exemplaire ${index + 1}',
        excludeSemantics: true,
        child: MouseRegion(
          cursor: w.onOpen == null
              ? SystemMouseCursors.basic
              : SystemMouseCursors.click,
          child: GestureDetector(
            onTap: w.onOpen == null ? null : () => w.onOpen!(index),
            child: image,
          ),
        ),
      );
      if (w.onDropImage case final onDrop?) {
        body = DesignDropTarget(
          dropKey: ForgeKeys.copyDrop(w.groupId, index),
          onImage: (path) => onDrop(index, path),
          overlay: (context) => TileDropOverlay(dropOnTileLabel(w.name)),
          child: body,
        );
      }
      return Positioned(
        key: ForgeKeys.copyTile(w.groupId, index),
        left: w.offset * i,
        top: open ? -CardFan.lift : 0,
        width: w.tileWidth,
        height: tileHeight,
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
                child: IgnorePointer(
                  child: CustomPaint(
                    foregroundPainter: DashedBorder(color: c.wa),
                  ),
                ),
              ),
            // Filet `bg` d'un pixel : il sépare les tranches.
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: c.bg),
                  borderRadius: BorderRadius.circular(ForgeRadius.card),
                ),
              ),
            ),
            Positioned.fill(child: body),
            if (outline)
              Positioned(
                left: -3,
                top: -3,
                right: -3,
                bottom: -3,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: c.pr, width: 2),
                      borderRadius: BorderRadius.circular(ForgeRadius.card),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    final fan = MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: SizedBox(
        key: w.start == 0 ? ForgeKeys.copyFan(w.groupId) : null,
        width: width,
        height: tileHeight,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (var i = 0; i < n; i++) tile(i),
            if (_flash)
              Positioned.fill(
                child: IgnorePointer(
                  child: SizedBox.shrink(key: ForgeKeys.copyFlash(w.groupId)),
                ),
              ),
          ],
        ),
      ),
    );
    if (!w.caption) return Align(alignment: Alignment.topLeft, child: fan);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        fan,
        SizedBox(
          width: width,
          child: Text(
            w.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ForgeText.ui(ForgeSize.body, color: c.fg1),
          ),
        ),
        Transform.translate(
          offset: const Offset(0, -4),
          child: SizedBox(
            width: width,
            child: Row(
              spacing: 6,
              children: [
                Flexible(
                  child: Text(
                    w.legend,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
                  ),
                ),
                // Maquette H3 : « Perso » après la légende ; FT-099 (M5) :
                // une image manquante garde sa puce.
                if (w.copies.any((c) => c.missingDesign != null))
                  const Flexible(
                    child: ForgeChip(
                      missingDesignTitle,
                      tone: ForgeChipTone.warn,
                      icon: ForgeIcons.alert,
                    ),
                  )
                else if (w.copies.any((c) => c.design != null))
                  const ForgeChip(persoLabel, tone: ForgeChipTone.inv),
                if (w.modified)
                  ModifiedDot(key: ForgeKeys.copyModified(w.groupId)),
                if (w.designCount > 0)
                  DesignCountBadge(
                    key: ForgeKeys.designCount(w.copies.first.key),
                    count: w.designCount,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
