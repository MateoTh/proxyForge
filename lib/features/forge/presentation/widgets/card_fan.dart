import '../../../../l10n/app_strings.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/models/print_settings.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../motion/fading_art.dart';
import '../motion/motion_value.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_motion.dart';
import '../theme/forge_radius.dart';
import '../theme/forge_text.dart';
import 'card_format_scope.dart';
import 'card_tile.dart';
import 'design_tiles.dart';
import 'forge_chip.dart';
import '../theme/forge_icons.dart';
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
    this.twoSided = TwoSidedPrint.both,
  });

  /// FT-139 : réglage du deck ; un exemplaire qui y fait exception porte son
  /// repère (« Avant seul »).
  final TwoSidedPrint twoSided;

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

  /// Change à chaque « Appliquer aux N » sur cette carte : la vague MA1
  /// parcourt les exemplaires de gauche à droite (FT-128, à la place du
  /// contour de 300 ms de FT-122).
  final Object? flashToken;

  final bool Function(int index)? isFlipped;
  final void Function(int index)? onOpen;
  final void Function(int index)? onFlip;

  /// Loupe sur la dernière tuile (écart 4 validé) ; `null` : pas de loupe.
  final VoidCallback? onZoom;
  final void Function(int index, String path)? onDropImage;

  /// Soulèvement de l'exemplaire ouvert.
  static const double lift = 10;

  @override
  State<CardFan> createState() => _CardFanState();
}

class _CardFanState extends State<CardFan> {
  bool _hover = false;

  /// Cette mise à jour est un « Appliquer aux N » : la vague part.
  bool _wave = false;

  /// L'exemplaire ouvert vient d'apparaître dans ce segment (MA2 : contour
  /// en 50 ms) ; sinon il passe d'un exemplaire à l'autre (MA4 : 200 ms).
  bool _opening = false;

  /// FT-128 (MA1) : l'art d'un exemplaire — l'impression ou le design ; la
  /// langue et la face montrée n'en font pas partie (R5).
  static Object _artOf(PreviewCard card) => switch (card.design) {
    final d? => 'perso-${d.id}',
    // FT-138 : l'art MPC, recto et verso.
    null when card.hasMpc =>
      'mpc-${card.mpc?.id}-${card.mpcBack?.id}-${card.set}-${card.number}',
    null => '${card.set}-${card.number}',
  };

  /// FT-128 (MA1) : départ de l'exemplaire [index] dans la vague ; 60 ms
  /// d'écart, la vague entière tenant en 600 ms (fondu du dernier compris).
  Duration _waveDelay(int index) {
    final n = widget.total;
    if (n <= 1) return Duration.zero;
    final last = ForgeMotion.waveCap - ForgeMotion.artFade;
    final step = math.min(
      ForgeMotion.waveStep.inMicroseconds,
      last.inMicroseconds / (n - 1),
    );
    return Duration(microseconds: (step * index).round());
  }

  bool _holds(int? index) =>
      index != null &&
      index >= widget.start &&
      index < widget.start + widget.copies.length;

  /// FT-128 (MA2) : la grille remonte en même temps que le panneau (de 50
  /// à 250 ms à l'ouverture, après le contour) ; d'un exemplaire à l'autre,
  /// en 200 ms ; en moins de mouvement, elle saute à sa place.
  void _reveal({required bool opening}) {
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
    if (ForgeMotion.reducedOf(context)) {
      position.jumpTo(target);
      return;
    }
    if (!opening) {
      position.animateTo(
        target,
        duration: ForgeMotion.panel,
        curve: ForgeMotion.curve,
      );
      return;
    }
    final lead = ForgeMotion.panelOutlineLead;
    final total = lead + ForgeMotion.panel;
    position.animateTo(
      target,
      duration: total,
      curve: Interval(
        lead.inMicroseconds / total.inMicroseconds,
        1,
        curve: ForgeMotion.curve,
      ),
    );
  }

  @override
  void didUpdateWidget(CardFan old) {
    super.didUpdateWidget(old);
    if (_holds(widget.openIndex) && widget.openIndex != old.openIndex) {
      final opening = old.openIndex == null;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _reveal(opening: opening),
      );
    }
    final token = widget.flashToken;
    _wave = token != null && !identical(token, old.flashToken);
    _opening = old.openIndex == null && widget.openIndex != null;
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
    final reduced = ForgeMotion.reducedOf(context);

    // FT-139 : tous pareils, le mot n'est que sur l'exemplaire du dessus ;
    // mélangés (Q8), sur chacun de ceux qui font exception.
    final marks = [for (final card in w.copies) card.exceptionTo(w.twoSided)];
    final mixed = marks.toSet().length > 1;

    Widget tile(int i) {
      final card = w.copies[i];
      final mark = mixed || i == last ? marks[i] : null;
      final index = w.start + i;
      final open = w.openIndex == index;
      final backUrl = card.backThumbnailUrl;
      final flipped = backUrl != null && (w.isFlipped?.call(index) ?? false);
      final shown = flipped ? backUrl : card.thumbnailUrl;
      Widget image = ClipRRect(
        borderRadius: BorderRadius.circular(ForgeRadius.card),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: c.sf2),
            if (card.missingDesign != null) const MissingDesignFace(),
            if (card.missingDesign == null)
              FadingArt(
                fadeKey: ForgeKeys.copyArt(w.groupId, index),
                previousKey: ForgeKeys.copyArtPrevious(w.groupId, index),
                artId: _artOf(card),
                image: shown == null ? null : w.thumbnailImage(shown),
                duration: ForgeMotion.pick(
                  ForgeMotion.artFade,
                  reduced: reduced,
                ),
                delay: _wave && !reduced ? _waveDelay(index) : Duration.zero,
              ),
            TileBadges(
              leading: [
                if (card.dfc && backUrl == null)
                  Padding(
                    padding: const EdgeInsets.all(6),
                    child: DfcBadge(sides: mark),
                  ),
                if (card.dfc && backUrl != null)
                  FlipBadgeButton(
                    key: ForgeKeys.copyFlip(w.groupId, index),
                    flipped: flipped,
                    sides: mark,
                    onTap: () => w.onFlip?.call(index),
                  ),
              ],
              qty: i == last && w.badge
                  ? QtyBadge(key: ForgeKeys.cardQty(card.key), qty: w.total)
                  : null,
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
        label: [
          AppStrings.of(context).copyTileLabel(w.name, index),
          if (marks[i] case final value?)
            AppStrings.of(context).sidesMark(value),
        ].join(', '),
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
          overlay: (context) =>
              TileDropOverlay(AppStrings.of(context).dropOnTileLabel(w.name)),
          child: body,
        );
      }
      // FT-128 (MA4) : levée de 10 px en 200 ms d'un exemplaire à l'autre ;
      // le contour d'accent suit (50 ms à l'ouverture, MA2) ; sans
      // transition en moins de mouvement.
      final liftDuration = reduced ? Duration.zero : ForgeMotion.copyLift;
      final outlineDuration = reduced
          ? Duration.zero
          : _opening
          ? ForgeMotion.panelOutlineLead
          : ForgeMotion.copyLift;
      return MotionValue(
        value: open ? 1 : 0,
        duration: liftDuration,
        builder: (context, lift, child) => Positioned(
          key: ForgeKeys.copyTile(w.groupId, index),
          left: w.offset * i,
          top: -CardFan.lift * lift,
          width: w.tileWidth,
          height: tileHeight,
          child: child!,
        ),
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
            Positioned(
              left: -3,
              top: -3,
              right: -3,
              bottom: -3,
              child: IgnorePointer(
                child: MotionValue(
                  value: open ? 1 : 0,
                  duration: outlineDuration,
                  builder: (context, v, child) => v == 0
                      ? const SizedBox.shrink()
                      : Opacity(
                          key: ForgeKeys.copyOutline(w.groupId, index),
                          opacity: v.clamp(0.0, 1.0),
                          child: child,
                        ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: c.pr, width: 2),
                      borderRadius: BorderRadius.circular(ForgeRadius.card),
                    ),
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
          children: [for (var i = 0; i < n; i++) tile(i)],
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
                  Flexible(
                    child: ForgeChip(
                      AppStrings.of(context).missingDesignTitle,
                      tone: ForgeChipTone.warn,
                      icon: ForgeIcons.alert,
                    ),
                  )
                else if (w.copies.any((c) => c.design != null))
                  ForgeChip(
                    AppStrings.of(context).persoLabel,
                    tone: ForgeChipTone.inv,
                  ),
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
