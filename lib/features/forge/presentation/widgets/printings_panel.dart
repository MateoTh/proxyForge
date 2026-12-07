import 'package:flutter/material.dart';

import '../../domain/models/card_language.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/models/design.dart';
import '../../domain/models/printing.dart';
import '../../domain/printing_strip.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'card_tile.dart' show ThumbnailImage;
import 'design_tiles.dart';
import 'forge_buttons.dart';
import 'horizontal_strip.dart';
import 'language_selector.dart';
import 'printing_tile.dart';
import 'skeleton.dart';

/// Panneau ancré au-dessus du pied (h 316) : en-tête nom + méta + `x`, bande
/// horizontale d'impressions, ou squelettes, ou « indisponibles ».
class PrintingsPanel extends StatelessWidget {
  const PrintingsPanel({
    super.key,
    required this.preview,
    required this.thumbnailImage,
    required this.onClose,
    required this.onSelect,
    required this.onRetry,
    this.onApplyCount,
    this.onRegroup,
    this.onImportDesign,
    this.onSelectDesign,
    this.onRevert,
    this.onDropImage,
    this.onLanguage,
    this.onRetryLanguages,
    this.onZoomPrinting,
    this.onHoverPrinting,
  });

  /// FT-084 : loupe d'une impression (n'applique pas) et survol, pour
  /// Espace.
  final ValueChanged<CardKey>? onZoomPrinting;
  final void Function(CardKey key, bool hover)? onHoverPrinting;

  /// FT-080 : sélecteur « Langue » ; `null` (« Langue préférée ») retire le
  /// suffixe. `null` : pas de sélecteur.
  final ValueChanged<CardLanguage?>? onLanguage;

  /// FT-080 : « Réessayer » du menu des langues.
  final VoidCallback? onRetryLanguages;

  /// FT-077 : tuile « Importer une image » ; `null` : pas de Mes designs.
  final VoidCallback? onImportDesign;

  /// FT-077 : clic sur un design proposé.
  final ValueChanged<Design>? onSelectDesign;

  /// FT-077 : « Revenir à Scryfall » d'un groupe sur un design.
  final VoidCallback? onRevert;

  /// FT-077 : image déposée sur le panneau (desktop).
  final ValueChanged<String>? onDropImage;

  /// La carte ouverte peut recevoir un design (une carte du deck connue).
  bool get _designable =>
      _splittable &&
      onImportDesign != null &&
      preview.openCard!.oracleId != null;

  static const double height = 316;

  /// Largeur gardée au nom avant de compacter le sélecteur « Langue ».
  static const double _minNameWidth = 120;

  final PreviewState preview;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onClose;
  final void Function(ArtworkVariant variant) onSelect;
  final VoidCallback onRetry;

  /// FT-065 : compteur « Appliquer à [n] sur N » ; `null` : pas de compteur.
  final ValueChanged<int>? onApplyCount;

  /// FT-065 : « Tout regrouper », affiché si la carte est répartie.
  final VoidCallback? onRegroup;

  /// Une carte du deck (pas un jeton) : elle a un compteur (FT-065).
  bool get _splittable {
    final card = preview.openCard;
    return card != null &&
        onApplyCount != null &&
        !preview.tokens.any((t) => t.key == card.key);
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final card = preview.openCard;
    final variants = preview.openVariants;
    final groups = card == null
        ? const <PreviewCard>[]
        : preview.groupOf(card.groupId);
    final split = groups.length > 1;
    final total = groups.fold(0, (sum, g) => sum + g.qty);
    final meta = switch (preview.printings) {
      PrintingsLoad.loading => 'Chargement des impressions…',
      PrintingsLoad.ready => printingsMeta(variants?.length ?? 0),
      PrintingsLoad.failed || PrintingsLoad.idle => '',
    };
    final panel = Container(
      height: height,
      decoration: BoxDecoration(
        color: c.sf,
        border: Border(top: BorderSide(color: c.hl)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x24191E25),
            blurRadius: 24,
            offset: Offset(0, -8),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            height: 52,
            padding: const EdgeInsets.only(left: 28, right: 16),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.hl)),
            ),
            child: Row(
              spacing: 12,
              children: [
                // Nom, groupe et compteur rétrécissent (ellipse) avant les
                // actions de droite.
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) {
                      // FT-080 : le sélecteur « Langue » complet s'il tient à
                      // côté du compteur et d'un nom lisible, compact sinon.
                      final language =
                          onLanguage != null && preview.openLanguage != null;
                      final counter = _splittable && card!.qty > 1
                          ? _ApplyCounter.widthOf(
                              context,
                              preview.applyTo,
                              card.qty,
                            )
                          : 0.0;
                      // Fixe hors sélecteur : séparateurs (1) et espacements
                      // (12) entre nom, groupe, compteur et sélecteur.
                      final children =
                          1 +
                          (_splittable && split ? 1 : 0) +
                          (_splittable ? 2 : 0) +
                          2;
                      final fixed =
                          counter +
                          (_splittable ? 1 : 0) +
                          1 +
                          12 * (children - 1);
                      final compact =
                          language &&
                          LanguageSelector.fullWidth(context, preview) +
                                  fixed +
                                  _minNameWidth >
                              box.maxWidth;
                      // Même compact il ne tient pas (en-tête saturé) : pas
                      // de sélecteur plutôt qu'un débordement.
                      final room =
                          !compact ||
                          LanguageSelector.compactWidth(context, preview) +
                                  fixed <=
                              box.maxWidth;
                      return Row(
                        spacing: 12,
                        children: [
                          Flexible(
                            child: Text(
                              // FT-079 : le nom imprimé d'une carte localisée.
                              card?.printedName ?? card?.name ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ForgeText.ui(
                                16,
                                color: c.fg1,
                                weight: FontWeight.w600,
                              ).copyWith(letterSpacing: -.16),
                            ),
                          ),
                          if (_splittable && split)
                            Flexible(
                              child: Text(
                                groupHeader(card!.code),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ForgeText.ui(13, color: c.fg3),
                              ),
                            ),
                          if (_splittable) ...[
                            Container(width: 1, height: 20, color: c.hl),
                            if (card!.qty == 1)
                              Flexible(
                                child: Text(
                                  singleCopyLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: ForgeText.ui(13, color: c.fg3),
                                ),
                              )
                            else
                              _ApplyCounter(
                                value: preview.applyTo,
                                total: card.qty,
                                enabled:
                                    preview.printings != PrintingsLoad.failed,
                                onChanged: onApplyCount!,
                              ),
                          ],
                          if (language && room) ...[
                            Container(width: 1, height: 20, color: c.hl),
                            // Taille naturelle : le nom et le groupe (Flexible)
                            // cèdent la place d'abord.
                            LanguageSelector(
                              preview: preview,
                              compact: compact,
                              onChanged: onLanguage!,
                              onRetry: onRetryLanguages ?? () {},
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),
                if (card?.design != null && onRevert != null)
                  Row(
                    spacing: 8,
                    children: [
                      ForgeSecondaryButton(
                        key: ForgeKeys.revertToScryfall,
                        label: revertLabel,
                        icon: ForgeIcons.undo,
                        onPressed: onRevert,
                      ),
                      Text(card!.code, style: ForgeText.mono(12, color: c.fg3)),
                    ],
                  ),
                if (_splittable && split)
                  Tooltip(
                    message: regroupTooltip(total, card!.code),
                    decoration: BoxDecoration(
                      color: c.tip,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    textStyle: ForgeText.ui(12, color: c.tipFg),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    child: ForgeSecondaryButton(
                      key: ForgeKeys.regroupButton,
                      label: regroupLabel,
                      icon: ForgeIcons.merge,
                      onPressed: onRegroup,
                    ),
                  ),
                // FT-077 : la place va à « Revenir à Scryfall ».
                if (card?.design == null)
                  Text(meta, style: ForgeText.ui(13, color: c.fg3)),
                SizedBox.square(
                  dimension: 32,
                  child: IconButton(
                    key: ForgeKeys.printingsClose,
                    padding: EdgeInsets.zero,
                    style: IconButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: Icon(ForgeIcons.x, size: 18, color: c.fg3),
                    onPressed: onClose,
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: _body(context, variants)),
        ],
      ),
    );
    final onDrop = onDropImage;
    if (onDrop == null || !_designable) return panel;
    return DesignDropTarget(
      dropKey: ForgeKeys.printingsDrop,
      onImage: onDrop,
      overlay: (context) => _PanelDropOverlay(cardName: card!.name),
      child: panel,
    );
  }

  Widget _body(BuildContext context, List<ArtworkVariant>? variants) {
    final c = ForgeColors.of(context);
    switch (preview.printings) {
      case PrintingsLoad.loading:
      case PrintingsLoad.idle:
        return HorizontalStrip(
          itemCount: 4,
          itemBuilder: (_, _) => const SkeletonTile.printing(),
        );
      case PrintingsLoad.failed:
        return Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Icon(ForgeIcons.alert, size: 16, color: c.fg4),
              Text(
                'Impressions indisponibles',
                style: ForgeText.ui(13, color: c.fg3),
              ),
              Text('·', style: ForgeText.ui(13, color: c.fg4)),
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: onRetry,
                  child: Text(
                    'Réessayer',
                    style: ForgeText.ui(13, color: c.prt).copyWith(
                      decoration: TextDecoration.underline,
                      decorationColor: c.prt,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      case PrintingsLoad.ready:
        final card = preview.openCard;
        final groups = card == null
            ? const <PreviewCard>[]
            : preview.groupOf(card.groupId);
        // Pas de `×n` ni de séparateur pour un exemplaire unique (1G).
        // FT-080 AC-0 : par impression, toutes langues confondues ; deux
        // groupes de langues différentes sur une impression : « ×6 FR ».
        final carriedGroups = <CardKey, List<PreviewCard>>{
          if (_splittable && groups.fold(0, (n, g) => n + g.qty) > 1)
            for (final g in groups) g.variantKey: [],
        };
        for (final g in groups) {
          carriedGroups[g.variantKey]?.add(g);
        }
        final carried = {
          for (final MapEntry(:key, :value) in carriedGroups.entries)
            key: value.fold(0, (n, g) => n + g.qty),
        };
        List<String>? carriedLabels(CardKey key) {
          final on = carriedGroups[key];
          if (on == null || on.length < 2) return null;
          return [for (final g in on) '×${g.qty} ${g.lang.tag}'];
        }

        final current = card?.variantKey;
        // FT-065 : impressions portées d'abord (le groupe ouvert en tête),
        // un séparateur, puis les autres.
        final all = variants ?? const <ArtworkVariant>[];
        // FT-080 : langue du groupe, repères et vignettes de la bande.
        final language = preview.openLanguage;
        final note =
            language != null &&
                language != CardLanguage.en &&
                preview.openOnlyEnglish
            ? onlyEnglishNote(
                card!.code,
                language: language,
                alternative: preview.alternativeFor(card),
              )
            : null;
        // FT-084 : ordre partagé avec la vue grande carte (← →).
        final ordered = PrintingStrip.order(
          all,
          current: current,
          carried: carried.keys.toSet(),
        );
        // FT-077 : « Importer », puis les designs de la carte (plus récent
        // d'abord), un séparateur, puis Scryfall.
        final designs = _designable
            ? preview.designsFor(card!.oracleId)
            : const <Design>[];
        final lead = <Widget>[
          if (_designable)
            Align(
              alignment: Alignment.topLeft,
              child: ImportDesignTile(
                key: ForgeKeys.importDesign,
                onTap: onImportDesign!,
              ),
            ),
          for (final d in designs)
            Align(
              alignment: Alignment.topLeft,
              child: DesignTile(
                key: ForgeKeys.designTile(d.id),
                design: d,
                thumbnailImage: thumbnailImage,
                selected: card?.design?.id == d.id,
                carried: carried[CardKey('perso-${d.id}')],
                tooltip: card?.design?.id == d.id
                    ? null
                    : applyTooltip(preview.applyTo, total: card!.qty),
                onTap: () => onSelectDesign?.call(d),
              ),
            ),
          if (designs.isNotEmpty)
            Center(
              key: ForgeKeys.designsSeparator,
              child: Container(
                width: 1,
                height: 190,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                color: c.bd,
              ),
            ),
        ];
        final tip = _splittable && card != null && card.qty > 1
            ? applyTooltip(preview.applyTo, total: card.qty)
            : null;
        return HorizontalStrip(
          itemCount: lead.length + ordered.length + (note == null ? 0 : 1),
          itemBuilder: (context, i) {
            if (i < lead.length) return lead[i];
            if (i == lead.length + ordered.length) {
              return Align(
                alignment: Alignment.topLeft,
                child: Container(
                  key: ForgeKeys.languageNote,
                  width: 280,
                  margin: const EdgeInsets.only(left: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: c.bg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      Icon(ForgeIcons.info, size: 16, color: c.fg4),
                      Expanded(
                        child: Text(
                          note!,
                          style: ForgeText.ui(13, color: c.fg3),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }
            final v = ordered[i - lead.length];
            if (v == null) {
              return Center(
                key: ForgeKeys.printingsSeparator,
                child: Container(
                  width: 1,
                  height: 190,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  color: c.bd,
                ),
              );
            }
            return Align(
              alignment: Alignment.topLeft,
              child: PrintingTile(
                key: ValueKey('printing-${v.key.value}'),
                variant: v,
                thumbnailImage: thumbnailImage,
                carried: carried[v.key],
                carriedLabels: carriedLabels(v.key),
                tooltip: v.key == current ? null : tip,
                language: language == CardLanguage.en ? null : language,
                inLanguage: preview.inLanguage(v),
                shownLanguage: PrintingStrip.shownLanguage(
                  current: v.key == current,
                  cardLanguage: card!.lang.code,
                  inLanguage: preview.inLanguage(v),
                  language: language,
                ),
                onTap: () => onSelect(v),
                onZoom: onZoomPrinting == null
                    ? null
                    : () => onZoomPrinting!(v.key),
                onHover: onHoverPrinting == null
                    ? null
                    : (h) => onHoverPrinting!(v.key, h),
              ),
            );
          },
        );
    }
  }
}

/// Compteur « Appliquer à [− n +] sur N » (FT-065, maquette I) : h 32,
/// cases 30, radius 8, bordure `bd` ; − grisé à 1, + grisé à N ; grisé
/// entier hors connexion.
class _ApplyCounter extends StatelessWidget {
  /// Largeur du compteur (textes mesurés, cases de 30) : le panneau en
  /// tient compte pour le sélecteur « Langue » (FT-080).
  static double widthOf(BuildContext context, int value, int total) {
    double text(String t, TextStyle style) {
      final painter = TextPainter(
        text: TextSpan(text: t, style: style),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    final digits = text(
      '$value',
      ForgeText.mono(
        13,
        color: const Color(0xFF000000),
        weight: FontWeight.w500,
      ),
    );
    return text(
          applyToLabel,
          ForgeText.ui(13, color: const Color(0xFF000000)),
        ) +
        8 +
        2 + // bordure
        30 +
        (digits < 30 ? 30 : digits) +
        30 +
        8 +
        text(
          applyOfLabel(total),
          ForgeText.ui(13, color: const Color(0xFF000000)),
        );
  }

  const _ApplyCounter({
    required this.value,
    required this.total,
    required this.enabled,
    required this.onChanged,
  });

  final int value;
  final int total;
  final bool enabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    Widget step(Key key, IconData icon, int to, bool active) => SizedBox(
      width: 30,
      height: 30,
      child: IconButton(
        key: key,
        padding: EdgeInsets.zero,
        iconSize: 16,
        style: IconButton.styleFrom(shape: const RoundedRectangleBorder()),
        color: c.fg2,
        disabledColor: c.fg2.withValues(alpha: .45),
        icon: Icon(icon),
        onPressed: active ? () => onChanged(to) : null,
      ),
    );
    final counter = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        Text(applyToLabel, style: ForgeText.ui(13, color: c.fg3)),
        Container(
          height: 32,
          decoration: BoxDecoration(
            color: c.sf,
            border: Border.all(color: c.bd),
            borderRadius: BorderRadius.circular(8),
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              step(
                ForgeKeys.applyMinus,
                ForgeIcons.minus,
                value - 1,
                value > 1,
              ),
              Container(
                constraints: const BoxConstraints(minWidth: 30),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.symmetric(vertical: BorderSide(color: c.hl)),
                ),
                child: Text(
                  '$value',
                  style: ForgeText.mono(
                    13,
                    color: c.fg1,
                    weight: FontWeight.w500,
                  ),
                ),
              ),
              step(
                ForgeKeys.applyPlus,
                ForgeIcons.plus,
                value + 1,
                value < total,
              ),
            ],
          ),
        ),
        Text(applyOfLabel(total), style: ForgeText.ui(13, color: c.fg3)),
      ],
    );
    return enabled
        ? counter
        : Opacity(opacity: .45, child: IgnorePointer(child: counter));
  }
}

/// Voile du panneau pendant le survol d'un fichier (maquette A1a).
class _PanelDropOverlay extends StatelessWidget {
  const _PanelDropOverlay({required this.cardName});

  final String cardName;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.prbg.withValues(alpha: .96),
        border: Border.all(color: c.pr, width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          Icon(ForgeIcons.upload, size: 22, color: c.prt),
          Text(
            dropOnPanelLabel(cardName),
            style: ForgeText.ui(14, color: c.prt, weight: FontWeight.w600),
          ),
          Text(dropOnPanelHint, style: ForgeText.ui(12, color: c.fg3)),
        ],
      ),
    );
  }
}
