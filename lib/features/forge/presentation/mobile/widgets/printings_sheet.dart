import 'package:flutter/material.dart';

import '../../../domain/models/card_language.dart';
import '../../../domain/models/deck_entry.dart';
import '../../../domain/models/design.dart';
import '../../../domain/models/printing.dart';
import '../../cubit/forge_state.dart';
import '../../formats.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../../widgets/card_tile.dart' show ThumbnailImage;
import '../../widgets/design_tiles.dart';
import '../../widgets/skeleton.dart';
import '../mobile_formats.dart';
import '../mobile_keys.dart';
import 'mobile_buttons.dart';
import 'mobile_card_tile.dart' show CheckBadge;

/// Feuille des impressions (maquette rangée 3) : poignée, en-tête nom + méta
/// + croix, carrousel de variantes 124 × 173, bouton « Conserver / Utiliser
/// <code> » qui ferme. Le choix est immédiat (`selectVariant`, FT-009).
class PrintingsSheet extends StatelessWidget {
  const PrintingsSheet({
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
    this.onLanguage,
    this.onRetryLanguages,
  });

  /// FT-080 : ligne « Langue », liste des langues, « Imprimer en anglais » ;
  /// `null` (« Langue préférée ») retire le suffixe.
  final ValueChanged<CardLanguage?>? onLanguage;
  final VoidCallback? onRetryLanguages;

  /// La carte ouverte a une langue réglable (pas un jeton).
  bool get _languageable => onLanguage != null && preview.openLanguage != null;

  /// FT-077 : tuile « Importer », designs proposés, « Revenir à Scryfall ».
  final VoidCallback? onImportDesign;
  final ValueChanged<Design>? onSelectDesign;
  final VoidCallback? onRevert;

  bool get _designable =>
      _splittable &&
      onImportDesign != null &&
      preview.openCard!.oracleId != null;

  final PreviewState preview;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onClose;
  final void Function(ArtworkVariant variant) onSelect;
  final VoidCallback onRetry;

  /// FT-065 : compteur « Appliquer à [n] sur N » et « Tout regrouper ».
  final ValueChanged<int>? onApplyCount;
  final VoidCallback? onRegroup;

  bool get _splittable {
    final card = preview.openCard;
    return card != null &&
        onApplyCount != null &&
        !preview.tokens.any((t) => t.key == card.key);
  }

  /// Hauteur du carrousel : `padding 6 + 16` + image 173 + code + artiste +
  /// étiquette (≈ 241, polices de repli comprises).
  static const double carouselHeight = 266;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final card = preview.openCard;
    final variants = preview.openVariants;
    final modified = card?.modified ?? false;
    final code = card?.code ?? '';
    return Container(
      key: MobileKeys.sheet,
      decoration: BoxDecoration(
        color: c.sf,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2E191E25),
            blurRadius: 24,
            offset: Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: _LanguagePane(
          enabled: _languageable,
          list: (close) => _languageList(context, card!, close),
          main: (openList) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Center(
                  child: Container(
                    width: 36,
                    height: 5,
                    decoration: BoxDecoration(
                      color: c.bd,
                      borderRadius: BorderRadius.circular(9999),
                    ),
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 8, 6),
                  child: Row(
                    spacing: 12,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 1,
                          children: [
                            Text(
                              card?.name ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ForgeText.ui(
                                17,
                                color: c.fg1,
                                weight: FontWeight.w600,
                              ).copyWith(letterSpacing: -0.01 * 17),
                            ),
                            Text(
                              // FT-080 : le nom imprimé d'abord (maquette G3a).
                              [
                                ?card?.printedName,
                                sheetMeta(
                                  preview.printings,
                                  variants?.length ?? 0,
                                  modified: modified,
                                  code: code,
                                ),
                              ].join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ForgeText.ui(12.5, color: c.fg3),
                            ),
                          ],
                        ),
                      ),
                      SizedBox.square(
                        dimension: 44,
                        child: IconButton(
                          key: MobileKeys.sheetClose,
                          padding: EdgeInsets.zero,
                          style: IconButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: Icon(ForgeIcons.x, size: 22, color: c.fg3),
                          onPressed: onClose,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_languageable) _languageRow(context, openList),
              if (_splittable) _splitControls(context, card!),
              if (card?.design != null && onRevert != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: OutlinedButton.icon(
                    key: MobileKeys.revertToScryfall,
                    onPressed: onRevert,
                    icon: const Icon(ForgeIcons.undo, size: 16),
                    label: Text('$revertLabel · ${card!.code}'),
                  ),
                ),
              _body(context, variants),
              if (_languageable && card!.lang != CardLanguage.en && card.lowRes)
                _lowResInset(context, card),
              if (_splittable && card!.qty > 1 && preview.applyTo < card.qty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Text(
                    sheetApplyNote(
                      preview.applyTo,
                      total: card.qty,
                      code: card.code,
                    ),
                    style: ForgeText.ui(12.5, color: c.fg3, height: 1.4),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: MobilePrimaryButton(
                  key: MobileKeys.sheetButton,
                  label: sheetButtonLabel(modified: modified, code: code),
                  onPressed: onClose,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Ligne « Langue » (48 px, maquette G3a) : code, nom, « · préférée » ou
  /// « · seule langue » (inerte), chevron vers la liste.
  Widget _languageRow(BuildContext context, VoidCallback openList) {
    final c = ForgeColors.of(context);
    final only = preview.openOnlyEnglish;
    final lang = only ? CardLanguage.en : preview.openLanguage!;
    final suffix = only
        ? onlyLanguageSuffix
        : preview.openLanguageChosen
        ? null
        : preferredLanguageSuffix;
    return Opacity(
      opacity: only ? .5 : 1,
      child: InkWell(
        key: MobileKeys.sheetLanguage,
        onTap: only ? null : openList,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: c.hl),
              bottom: BorderSide(color: c.hl),
            ),
          ),
          child: Row(
            spacing: 8,
            children: [
              Text(
                languageSelectorLabel,
                style: ForgeText.ui(15, color: c.fg1),
              ),
              const Spacer(),
              Text(lang.tag, style: ForgeText.mono(12, color: c.fg2)),
              Flexible(
                child: Text(
                  lang.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(15, color: c.fg2),
                ),
              ),
              if (suffix != null)
                Text(suffix, style: ForgeText.ui(15, color: c.fg4)),
              if (!only) Icon(Icons.chevron_right, size: 20, color: c.fg4),
            ],
          ),
        ),
      ),
    );
  }

  /// Encart basse définition (maquette G3a) : sans upscale sur mobile, une
  /// image hors anglais `lowres` sera floue ; « Imprimer en anglais ».
  Widget _lowResInset(BuildContext context, PreviewCard card) {
    final c = ForgeColors.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.wabg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Icon(ForgeIcons.alert, size: 16, color: c.wa),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                Text(
                  lowResMobileInset(card.lang, card.code),
                  style: ForgeText.ui(13, color: c.fg1, height: 1.4),
                ),
                GestureDetector(
                  key: MobileKeys.printInEnglish,
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onLanguage!(CardLanguage.en),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      printInEnglishLabel,
                      style: ForgeText.ui(
                        13,
                        color: c.prt,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Liste des langues (maquette G3b) : retour, « Langue préférée (…) »,
  /// « Langues de MOC 211 », une ligne par langue.
  Widget _languageList(
    BuildContext context,
    PreviewCard card,
    VoidCallback close,
  ) {
    final c = ForgeColors.of(context);
    final langs = preview.openPrintLanguages;
    final preferred = preview.preferredLanguage;
    void pick(CardLanguage? l) {
      onLanguage!(l);
      close();
    }

    Widget lowChip() => Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: c.wabg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(lowResMobileLabel, style: ForgeText.ui(12, color: c.wa)),
    );
    Widget check(bool on) => SizedBox(
      width: 22,
      child: on ? Icon(ForgeIcons.check, size: 20, color: c.prt) : null,
    );
    Widget row({
      required Key key,
      required List<Widget> children,
      required VoidCallback onTap,
    }) => InkWell(
      key: key,
      onTap: onTap,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.hl)),
        ),
        child: Row(spacing: 10, children: children),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 16, 8),
          child: Row(
            children: [
              SizedBox.square(
                dimension: 44,
                child: IconButton(
                  key: MobileKeys.sheetLanguageBack,
                  padding: EdgeInsets.zero,
                  icon: Icon(Icons.chevron_left, size: 26, color: c.prt),
                  onPressed: close,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      languageSelectorLabel,
                      style: ForgeText.ui(
                        17,
                        color: c.fg1,
                        weight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${card.name} · ${card.code}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ForgeText.ui(12.5, color: c.fg3),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        row(
          key: MobileKeys.sheetLanguagePreferred,
          onTap: () => pick(null),
          children: [
            Icon(ForgeIcons.undo, size: 16, color: c.fg3),
            Flexible(
              child: Text(
                preferredLanguageLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ForgeText.ui(15, color: c.fg1),
              ),
            ),
            Flexible(
              child: Text(
                preferredLanguageHint(preferred),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ForgeText.ui(15, color: c.fg4),
              ),
            ),
            const Spacer(),
            check(!preview.openLanguageChosen),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
          child: Text(
            printLanguagesCaption(card.code),
            style: ForgeText.ui(12, color: c.fg4, weight: FontWeight.w600),
          ),
        ),
        if (preview.openLanguagesFailed)
          row(
            key: MobileKeys.sheetLanguagesRetry,
            onTap: onRetryLanguages ?? () {},
            children: [
              Flexible(
                child: Text(
                  languagesFailed,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(15, color: c.fg3),
                ),
              ),
              Text('·', style: ForgeText.ui(15, color: c.fg4)),
              Text(languagesRetryLabel, style: ForgeText.ui(15, color: c.prt)),
            ],
          )
        else if (langs == null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Text(
              languagesLoading,
              style: ForgeText.ui(15, color: c.fg4),
            ),
          )
        else
          for (final l in langs)
            row(
              key: MobileKeys.sheetLanguageOption(l.language),
              onTap: () => pick(l.language),
              children: [
                SizedBox(
                  width: 34,
                  child: Text(
                    l.language.tag,
                    style: ForgeText.mono(12, color: c.fg2),
                  ),
                ),
                Expanded(
                  child: Text(
                    l.language.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(15, color: c.fg1),
                  ),
                ),
                if (l.lowRes) lowChip(),
                check(card.explicitLang == l.language),
              ],
            ),
        const SizedBox(height: 12),
      ],
    );
  }

  /// Rangée « Appliquer à [− n +] sur N » (boutons 44, maquette H1), ou
  /// « 1 exemplaire » ; « Tout regrouper » dessous si la carte est répartie.
  Widget _splitControls(BuildContext context, PreviewCard card) {
    final c = ForgeColors.of(context);
    final split = preview.isSplit(card.groupId);
    final total = preview
        .groupOf(card.groupId)
        .fold(0, (sum, g) => sum + g.qty);
    final n = preview.applyTo;
    Widget step(Key key, IconData icon, int to, bool active) => SizedBox(
      width: 44,
      height: 44,
      child: IconButton(
        key: key,
        padding: EdgeInsets.zero,
        iconSize: 20,
        style: IconButton.styleFrom(shape: const RoundedRectangleBorder()),
        color: c.fg2,
        disabledColor: c.fg2.withValues(alpha: .45),
        icon: Icon(icon),
        onPressed: active ? () => onApplyCount!(to) : null,
      ),
    );
    final counter = card.qty == 1
        ? Text(singleCopyLabel, style: ForgeText.ui(14, color: c.fg3))
        : Row(
            spacing: 10,
            children: [
              Flexible(
                child: Text(
                  applyToLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(14, color: c.fg3),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: c.sf,
                  border: Border.all(color: c.bd),
                  borderRadius: BorderRadius.circular(10),
                ),
                clipBehavior: Clip.antiAlias,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    step(MobileKeys.applyMinus, ForgeIcons.minus, n - 1, n > 1),
                    Container(
                      constraints: const BoxConstraints(minWidth: 44),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border.symmetric(
                          vertical: BorderSide(color: c.hl),
                        ),
                      ),
                      child: Text(
                        '$n',
                        style: ForgeText.mono(
                          15,
                          color: c.fg1,
                          weight: FontWeight.w500,
                        ),
                      ),
                    ),
                    step(
                      MobileKeys.applyPlus,
                      ForgeIcons.plus,
                      n + 1,
                      n < card.qty,
                    ),
                  ],
                ),
              ),
              Flexible(
                child: Text(
                  applyOfLabel(card.qty),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(14, color: c.fg3),
                ),
              ),
            ],
          );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          if (preview.printings == PrintingsLoad.failed)
            Opacity(opacity: .45, child: IgnorePointer(child: counter))
          else
            counter,
          if (split)
            MobileSecondaryButton(
              key: MobileKeys.regroupButton,
              label: regroupLabel,
              icon: ForgeIcons.merge,
              onPressed: onRegroup,
            ),
          if (split)
            Text(
              regroupTooltip(total, card.code),
              style: ForgeText.ui(12, color: c.fg4),
            ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, List<ArtworkVariant>? variants) {
    final c = ForgeColors.of(context);
    const padding = EdgeInsets.fromLTRB(20, 6, 20, 16);
    switch (preview.printings) {
      case PrintingsLoad.loading:
      case PrintingsLoad.idle:
        return SizedBox(
          height: carouselHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: padding,
            itemCount: 3,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, _) =>
                const SkeletonTile.printing(width: 124, height: 173),
          ),
        );
      case PrintingsLoad.failed:
        return SizedBox(
          height: 120,
          child: Center(
            // `Wrap` : le message et le lien passent à la ligne plutôt que de
            // déborder sur un écran étroit.
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              children: [
                Icon(ForgeIcons.alert, size: 16, color: c.fg4),
                Text(
                  printingsFailedMeta,
                  style: ForgeText.ui(13, color: c.fg3),
                ),
                Text('·', style: ForgeText.ui(13, color: c.fg4)),
                GestureDetector(
                  key: MobileKeys.sheetRetry,
                  onTap: onRetry,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      retryLabel,
                      style: ForgeText.ui(13, color: c.prt).copyWith(
                        decoration: TextDecoration.underline,
                        decorationColor: c.prt,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      case PrintingsLoad.ready:
        final card = preview.openCard;
        final groups = card == null
            ? const <PreviewCard>[]
            : preview.groupOf(card.groupId);
        // FT-080 AC-0 : par impression, toutes langues confondues.
        final carried = <CardKey, int>{};
        if (_splittable && groups.fold(0, (n, g) => n + g.qty) > 1) {
          for (final g in groups) {
            carried.update(
              g.variantKey,
              (n) => n + g.qty,
              ifAbsent: () => g.qty,
            );
          }
        }
        final current = card?.variantKey;
        final language = preview.openLanguage;
        // FT-065 : impressions portées d'abord, le groupe ouvert en tête.
        final all = variants ?? const <ArtworkVariant>[];
        final ordered = [
          ...all.where((v) => v.key == current),
          ...all.where((v) => v.key != current && carried.containsKey(v.key)),
          ...all.where((v) => v.key != current && !carried.containsKey(v.key)),
        ];
        // FT-077 : « Importer », les designs de la carte, puis Scryfall.
        final designs = _designable
            ? preview.designsFor(card!.oracleId)
            : const <Design>[];
        final lead = <Widget>[
          if (_designable)
            Align(
              alignment: Alignment.topLeft,
              child: ImportDesignTile(
                key: MobileKeys.importDesign,
                label: importMobileLabel,
                hint: importMobileHint,
                width: 124,
                height: 173,
                onTap: onImportDesign!,
              ),
            ),
          for (final d in designs)
            Align(
              alignment: Alignment.topLeft,
              child: DesignTile(
                key: MobileKeys.designTile(d.id),
                design: d,
                thumbnailImage: thumbnailImage,
                selected: card?.design?.id == d.id,
                carried: carried[CardKey('perso-${d.id}')],
                width: 124,
                height: 173,
                onTap: () => onSelectDesign?.call(d),
              ),
            ),
          if (designs.isNotEmpty)
            Center(
              key: MobileKeys.designsSeparator,
              child: Container(width: 1, height: 173, color: c.bd),
            ),
        ];
        return SizedBox(
          height: carouselHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: padding,
            itemCount: lead.length + ordered.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              if (i < lead.length) return lead[i];
              final v = ordered[i - lead.length];
              final inLanguage = preview.inLanguage(v);
              return MobileVariantTile(
                key: MobileKeys.variantTile(v.key),
                variant: v,
                thumbnailImage: thumbnailImage,
                carried: carried[v.key],
                language: language == CardLanguage.en ? null : language,
                inLanguage: inLanguage,
                shownLanguage: v.key == current
                    ? card!.lang.code
                    : inLanguage == true
                    ? language!.code
                    : null,
                onTap: () => onSelect(v),
              );
            },
          ),
        );
    }
  }
}

/// Variante d'impression (124 × 173) : anneau `pr` + coche si courante ; code
/// mono 12.5 + année mono 12 `fg4` ; artiste 12.5 `fg3` ; étiquette de cadre.
class MobileVariantTile extends StatelessWidget {
  const MobileVariantTile({
    super.key,
    required this.variant,
    required this.thumbnailImage,
    required this.onTap,
    this.carried,
    this.language,
    this.inLanguage,
    this.shownLanguage,
  });

  final ArtworkVariant variant;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onTap;

  /// Exemplaires portés par un groupe sur cette impression (FT-065).
  final int? carried;

  /// FT-080 : langue du groupe (hors anglais), présence de l'impression
  /// dans cette langue, langue de la vignette affichée.
  final CardLanguage? language;
  final bool? inLanguage;
  final String? shownLanguage;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final v = variant;
    final p = v.shown(shownLanguage);
    final lowRes = p.lang != 'en' && p.lowRes;
    final lang = language;
    final inLang = inLanguage;
    final label = frameLabel(p);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 124,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Container(
              height: 173,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                boxShadow: v.isCurrent
                    ? [
                        BoxShadow(color: c.pr, spreadRadius: 4),
                        BoxShadow(color: c.sf, spreadRadius: 2),
                      ]
                    : [BoxShadow(color: c.hl, spreadRadius: 1)],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(color: c.hl),
                    if (p.thumbnailUrl case final url?)
                      Image(
                        image: thumbnailImage(url),
                        fit: BoxFit.cover,
                        frameBuilder: (context, child, frame, wasSync) =>
                            frame == null && !wasSync
                            ? const SkeletonBox(radius: 0)
                            : child,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    if (v.isCurrent)
                      const Positioned(top: 8, left: 8, child: CheckBadge()),
                    // FT-080 : image hors anglais en basse définition.
                    if (lowRes)
                      Positioned(
                        left: 8,
                        bottom: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: c.wabg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            lowResMobileLabel,
                            style: ForgeText.ui(11, color: c.wa),
                          ),
                        ),
                      ),
                    if (carried case final n?)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: c.sf,
                            border: Border.all(color: c.hl),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '×$n',
                            style: ForgeText.mono(
                              12,
                              color: c.fg1,
                              weight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              spacing: 6,
              children: [
                Expanded(
                  child: Text(
                    cardCode(v.set, v.number),
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.mono(12.5, color: c.fg1),
                  ),
                ),
                Text(
                  '${p.releasedAt.year}',
                  style: ForgeText.mono(12, color: c.fg4),
                ),
              ],
            ),
            // FT-080 : `FR` / « pas en FR ».
            if (lang != null && inLang != null)
              Text(
                inLang ? lang.tag : notInLanguage(lang),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: inLang
                    ? ForgeText.mono(
                        11.5,
                        color: c.prt,
                        weight: FontWeight.w600,
                      )
                    : ForgeText.ui(11.5, color: c.fg4),
              ),
            Transform.translate(
              offset: const Offset(0, -2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 3,
                children: [
                  Text(
                    p.artist ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(12.5, color: c.fg3),
                  ),
                  if (label != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: c.prbg,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ForgeText.ui(
                          11,
                          color: c.prt,
                          weight: FontWeight.w500,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bascule la feuille entre son contenu et la liste des langues (FT-080,
/// maquette G3b) ; la liste se referme si la langue n'est plus réglable.
class _LanguagePane extends StatefulWidget {
  const _LanguagePane({
    required this.enabled,
    required this.main,
    required this.list,
  });

  final bool enabled;
  final Widget Function(VoidCallback openList) main;
  final Widget Function(VoidCallback close) list;

  @override
  State<_LanguagePane> createState() => _LanguagePaneState();
}

class _LanguagePaneState extends State<_LanguagePane> {
  bool _list = false;

  @override
  Widget build(BuildContext context) {
    if (_list && widget.enabled) {
      return widget.list(() => setState(() => _list = false));
    }
    return widget.main(() => setState(() => _list = true));
  }
}
