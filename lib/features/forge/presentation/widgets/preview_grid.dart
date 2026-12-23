import 'package:flutter/material.dart';

import 'dart:math' as math;

import '../../../../l10n/app_strings.dart';
import '../../domain/copy_slots.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/models/print_settings.dart';
import '../cubit/forge_state.dart';
import '../formats.dart';
import 'card_fan.dart';
import 'card_tile.dart';
import 'skeleton.dart';
import 'card_format_scope.dart';

/// Grille `auto-fill minmax(136, 1fr)`, `gap 14 × 12`. FT-122 : une carte
/// en plusieurs exemplaires est un éventail (décalage 30) qui occupe les
/// cases qu'il couvre ; trop large, il se resserre sur la rangée (jamais
/// sous 12 px par tranche), puis passe à la ligne en segments.
class PreviewGrid extends StatelessWidget {
  const PreviewGrid({
    super.key,
    required this.preview,
    required this.thumbnailImage,
    required this.onOpen,
    this.embedded = false,
    this.frameBadges = false,
    this.onDropImage,
    this.zoom,
    this.onOpenCopy,
    this.onFlipCopy,
    this.onDropCopy,
    this.revealLimit,
    this.twoSided = TwoSidedPrint.both,
  });

  /// FT-139 : le réglage « Cartes à deux côtés » du deck ; une carte qui
  /// dit autre chose porte son repère.
  final TwoSidedPrint twoSided;

  /// FT-122 : ordonnée (globale) du haut du panneau ; l'éventail ouvert
  /// défile au-dessus.
  final double Function()? revealLimit;

  /// FT-122 : clic sur un exemplaire de l'éventail.
  final void Function(String groupId, int index)? onOpenCopy;

  /// FT-122 : badge ⧉ d'un exemplaire.
  final ValueChanged<CopyRef>? onFlipCopy;

  /// FT-122 : image déposée sur un exemplaire (desktop).
  final void Function(CopyRef ref, String path)? onDropCopy;

  /// Décalage des tranches d'un éventail, et décalage minimal (FT-122).
  static const double fanStep = 30;
  static const double fanMinStep = 12;

  /// Haut de la grille : l'exemplaire ouvert de la 1ʳᵉ rangée est soulevé.
  static const double topPadding = 2 + CardFan.lift;

  /// FT-084 : face affichée et loupe.
  final TileZoomHooks? zoom;

  /// FT-077 : image déposée sur la tuile d'une carte (desktop).
  final void Function(CardKey key, String path)? onDropImage;

  /// FT-063 : badges ⓘ des cadres non reconnus (illustration sous 100 %).
  final bool frameBadges;

  static const double minTileWidth = 136;
  static const double columnGap = 12;
  static const double rowGap = 16;

  /// Hauteur du texte sous l'image : nom 13×1.4 + 6 − 3 + code 12×1.4 + marge.
  static const double captionHeight = 48;

  final PreviewState preview;
  final ThumbnailImage thumbnailImage;
  final void Function(CardKey key) onOpen;

  /// Dans le défilement commun de l'Aperçu (FT-022) : hauteur au contenu,
  /// c'est le parent qui défile.
  final bool embedded;

  /// Cartes consécutives de même `groupId` : une case, ou un cadre.
  static List<List<PreviewCard>> items(List<PreviewCard> cards) {
    final out = <List<PreviewCard>>[];
    for (final c in cards) {
      if (out.isNotEmpty && out.last.first.groupId == c.groupId) {
        out.last.add(c);
      } else {
        out.add([c]);
      }
    }
    return out;
  }

  /// Légende d'un éventail (FT-122) : FT-125 (retour d'essai), le badge
  /// ×N dit le nombre — un seul art, son code seul (« OTJ 272 ») ;
  /// plusieurs, « 4 × BLB 262 · 3 × DSK 272 ».
  ///
  /// Une image une seule fois, quels que soient l'art indisponible gardé
  /// (FT-138) et les côtés à imprimer (FT-139, Q8) ; si seule une partie des
  /// exemplaires fait exception au réglage [twoSided], la légende les compte
  /// (« KHM 114 · 1 arrière »).
  static String legendOf(
    PreviewState preview,
    String groupId, {
    TwoSidedPrint twoSided = TwoSidedPrint.both,
    AppStrings? strings,
  }) {
    final slots = preview.slotsOf(groupId);
    final lines = CopySlots.lines([for (final a in slots) a.image]);
    String code(CopyArt art) => _artCode(preview.groupShowing(groupId, art)!);
    final codes = lines.length == 1
        ? code(lines.first.art)
        : splitCodesLegend([
            for (final l in lines) (qty: l.qty, code: code(l.art)),
          ]);
    final marks = CopySlots.lines([
      for (final a in slots)
        preview.groupForArt(groupId, a)!.exceptionTo(twoSided),
    ]);
    if (strings == null || marks.length < 2) return codes;
    return [
      codes,
      for (final m in marks)
        if (m.art case final value?) strings.sidesCount(value, m.qty),
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final grid = LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth - 12;
        final columns = ((width + columnGap) / (minTileWidth + columnGap))
            .floor()
            .clamp(1, 12);
        final tileWidth = (width - columnGap * (columns - 1)) / columns;
        double span(int k) => tileWidth * k + columnGap * (k - 1);

        // FT-125 (retour d'essai, pivot de FT-122 AC-9) : la grille est en
        // flux ; un éventail prend sa largeur réelle et la tuile suivante le
        // suit, sans case laissée vide.
        final rowWidth = span(columns);
        final rows = <List<(double, Widget)>>[[]];
        var used = 0.0;
        void place(double w, Widget child) {
          if (used > 0 && used + columnGap + w > rowWidth + 0.5) {
            rows.add([]);
            used = 0;
          }
          rows.last.add((w, child));
          used += (used > 0 ? columnGap : 0) + w;
        }

        if (preview.loading) {
          for (var i = 0; i < preview.skeletonCount; i++) {
            place(
              tileWidth,
              SizedBox(
                height:
                    tileWidth / CardFormatScope.of(context).aspectRatio +
                    captionHeight,
                child: const SkeletonTile.grid(),
              ),
            );
          }
        } else {
          double fanWidth(int m, double step) => tileWidth + step * (m - 1);

          for (final item in items(preview.cards)) {
            final card = item.first;
            final slots = preview.slotsOf(card.groupId);
            if (slots.isNotEmpty) {
              final groupId = card.groupId;
              final copies = [
                for (final a in slots) preview.groupForArt(groupId, a)!,
              ];
              final n = copies.length;
              // (début, nombre, décalage) de chaque segment.
              final segments = <(int, int, double)>[];
              if (fanWidth(n, fanStep) <= rowWidth + 0.5) {
                segments.add((0, n, fanStep));
              } else if ((rowWidth - tileWidth) / (n - 1) >= fanMinStep) {
                segments.add((0, n, (rowWidth - tileWidth) / (n - 1)));
              } else {
                final per = math.max(
                  2,
                  ((rowWidth - tileWidth) / fanMinStep).floor() + 1,
                );
                for (var start = 0; start < n; start += per) {
                  final count = math.min(per, n - start);
                  if (count == 1 ||
                      fanWidth(count, fanStep) <= rowWidth + 0.5) {
                    segments.add((start, count, fanStep));
                  } else {
                    final step = (rowWidth - tileWidth) / (count - 1);
                    segments.add((start, count, step));
                  }
                }
              }
              final legend = legendOf(
                preview,
                groupId,
                twoSided: twoSided,
                strings: AppStrings.of(context),
              );
              final ref = preview.openCopyRef;
              final undo = preview.undo;
              final flash =
                  undo != null &&
                      undo.kind == PreviewUndoKind.appliedToAll &&
                      ref?.groupId == groupId
                  ? undo
                  : null;
              for (final (start, count, step) in segments) {
                final last = start + count == n;
                place(
                  fanWidth(count, step),
                  CardFan(
                    key: ValueKey('fan-$groupId-$start'),
                    groupId: groupId,
                    name: card.name,
                    copies: copies.sublist(start, start + count),
                    start: start,
                    total: n,
                    tileWidth: tileWidth,
                    offset: step,
                    thumbnailImage: thumbnailImage,
                    legend: legend,
                    openIndex: ref?.groupId == groupId ? ref!.index : null,
                    modified: preview.cardModified(groupId),
                    badge: start == 0,
                    caption: last,
                    flashToken: flash,
                    isFlipped: (i) =>
                        preview.isCopyFlipped(CopyRef(groupId, i)),
                    onOpen: card.identity == null || onOpenCopy == null
                        ? null
                        : (i) => onOpenCopy!(groupId, i),
                    onFlip: onFlipCopy == null
                        ? null
                        : (i) => onFlipCopy!(CopyRef(groupId, i)),
                    onZoom:
                        !last ||
                            zoom == null ||
                            !TileZoomHooks.zoomable(copies.last)
                        ? null
                        : () => zoom!.onZoom(copies.last.key),
                    revealLimit: revealLimit,
                    designCount: preview.designCount(copies.first),
                    twoSided: twoSided,
                    onDropImage: onDropCopy == null || card.identity == null
                        ? null
                        : (i, path) => onDropCopy!(CopyRef(groupId, i), path),
                  ),
                );
              }
              continue;
            }
            place(
              span(item.length),
              item.length == 1
                  ? CardTile(
                      key: ValueKey('tile-${card.artKey.value}'),
                      card: card,
                      thumbnailImage: thumbnailImage,
                      open: preview.open == card.key,
                      frameBadge: frameBadges && card.unknownFrame,
                      designCount: preview.designCount(card),
                      sidesMark: card.exceptionTo(twoSided),
                      preferredLanguage: preview.preferredLanguage,
                      onDropImage: onDropImage == null || card.identity == null
                          ? null
                          : (path) => onDropImage!(card.key, path),
                      onTap: card.identity == null
                          ? null
                          : () => onOpen(card.key),
                      flipped: zoom?.flipped.contains(card.key) ?? false,
                      onFlip: zoom == null
                          ? null
                          : () => zoom!.onFlip(card.key),
                      onZoom: zoom == null || !TileZoomHooks.zoomable(card)
                          ? null
                          : () => zoom!.onZoom(card.key),
                    )
                  : const SizedBox.shrink(),
            );
          }
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(6, topPadding, 6, 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: rowGap,
            children: [
              for (final row in rows)
                if (row.isNotEmpty)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: columnGap,
                    children: [
                      for (final (w, child) in row)
                        SizedBox(width: w, child: child),
                    ],
                  ),
            ],
          ),
        );
      },
    );
    return embedded ? grid : SingleChildScrollView(child: grid);
  }
}

/// Code d'un art dans la légende : le design, ou l'impression et la langue
/// choisie (FT-122).
String _artCode(PreviewCard card) {
  if (card.design case final d?) return d.name;
  if (card.mpcLabel case final label?) return label;
  final lang = card.explicitLang;
  return lang == null ? card.code : '${card.code} ${lang.tag}';
}
