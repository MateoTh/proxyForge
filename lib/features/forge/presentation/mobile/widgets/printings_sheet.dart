import 'package:flutter/material.dart';

import '../../../domain/models/card_language.dart';
import '../../../domain/models/deck_entry.dart';
import '../../../domain/models/design.dart';
import '../../../domain/models/printing.dart';
import '../../../domain/printing_strip.dart';
import '../../cubit/forge_state.dart';
import '../../formats.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../../widgets/card_tile.dart' show ThumbnailImage;
import '../../widgets/design_tiles.dart';
import '../../widgets/printing_tile.dart';
import '../../widgets/skeleton.dart';
import '../mobile_formats.dart';
import '../mobile_keys.dart';
import 'mobile_buttons.dart';
import 'mobile_import_sheet.dart' show MobileSheetHeader;
import '../../widgets/game_scope.dart';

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

  /// La carte ouverte peut recevoir un design : une carte du deck connue,
  /// ou un jeton (FT-113, sans compteur).
  bool get _designable {
    final card = preview.openCard;
    if (card == null || onImportDesign == null || card.identity == null) {
      return false;
    }
    return _splittable || preview.tokens.any((t) => t.key == card.key);
  }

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

  /// Hauteur de la bande : marge 14 + image 190 + code, artiste et puces
  /// (polices de repli comprises).
  static const double carouselHeight = 284;

  /// FT-113 AC-9 : le compteur vaut aussi pour un jeton (sans « Tout
  /// regrouper »).
  bool get _counted {
    final card = preview.openCard;
    return card != null &&
        onApplyCount != null &&
        (_splittable || preview.tokens.any((t) => t.key == card.key));
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final card = preview.openCard;
    final variants = preview.openVariants;
    final applying = _counted && card!.qty > 1 && preview.applyTo < card.qty;
    // FT-102 : l'aide sous la bande (MB6), ou la répartition en cours (MB8).
    final hint = switch (preview.printings) {
      PrintingsLoad.loading || PrintingsLoad.idle => printingsLoadingMeta,
      PrintingsLoad.failed => null,
      PrintingsLoad.ready =>
        applying
            ? sheetApplyNote(preview.applyTo, total: card.qty, code: card.code)
            : printingsSwipeHint(variants?.length ?? 0),
    };
    return Container(
      key: MobileKeys.sheet,
      // FT-102 (MB6) : filet haut `fg1`, sans ombre, angles droits.
      decoration: BoxDecoration(
        color: c.sf,
        border: Border(top: BorderSide(color: c.fg1)),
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
              MobileSheetHeader(
                title: card?.name ?? '',
                closeKey: MobileKeys.sheetClose,
                onClose: onClose,
              ),
              if (_languageable) _languageRow(context, openList),
              // FT-102 (MB6) : rien pour une carte à un exemplaire, comme sur
              // desktop ; le compteur dès deux (MB8), « Tout regrouper » si
              // la carte est répartie.
              if (_counted &&
                  (card!.qty > 1 ||
                      (_splittable && preview.isSplit(card.groupId))))
                _splitControls(context, card),
              if (card?.design != null && onRevert != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: MobileSecondaryButton(
                      key: MobileKeys.revertToScryfall,
                      label:
                          '${GameScope.copyOf(context).revertLabel} · '
                          '${card!.code}',
                      icon: ForgeIcons.undo,
                      onPressed: onRevert,
                    ),
                  ),
                ),
              _body(context, variants),
              if (hint != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Text(
                    // FT-080 : le nom imprimé d'abord (carte hors anglais).
                    [?card?.printedName, hint].join(' · '),
                    style: ForgeText.ui(
                      ForgeSize.caption,
                      color: c.fg3,
                      height: 1.5,
                    ),
                  ),
                ),
              if (_languageable && card!.lang != CardLanguage.en && card.lowRes)
                _lowResInset(context, card),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  /// Ligne « Langue » (FT-102, MB9) : « Langue » `body` `fg3`, puis un
  /// champ 44 « Français (préférée) » + chevron, qui ouvre la liste ;
  /// langue unique : grisée, inerte.
  Widget _languageRow(BuildContext context, VoidCallback openList) {
    final c = ForgeColors.of(context);
    final only = preview.openOnlyEnglish;
    final lang = only ? CardLanguage.en : preview.openLanguage!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Opacity(
        opacity: only ? .5 : 1,
        child: Row(
          spacing: 10,
          children: [
            Text(
              languageSelectorLabel,
              style: ForgeText.ui(ForgeSize.body, color: c.fg3),
            ),
            Expanded(
              child: InkWell(
                key: MobileKeys.sheetLanguage,
                onTap: only ? null : openList,
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.only(left: 12, right: 8),
                  decoration: BoxDecoration(
                    color: c.bg,
                    border: Border.all(color: c.bd),
                  ),
                  child: Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: Text(
                          languageFieldLabel(
                            lang,
                            only: only,
                            preferred: !preview.openLanguageChosen,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ForgeText.ui(ForgeSize.body, color: c.fg1),
                        ),
                      ),
                      if (!only)
                        Icon(ForgeIcons.chevDown, size: 16, color: c.fg3),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Encart basse définition (FT-102, MB9) : fond `sf2`, filet gauche 3
  /// `wa`, alerte + texte, puis « Imprimer en anglais » secondaire 44.
  Widget _lowResInset(BuildContext context, PreviewCard card) {
    final c = ForgeColors.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: c.sf2,
        border: Border(left: BorderSide(color: c.wa, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(ForgeIcons.alert, size: 16, color: c.wa),
              ),
              Expanded(
                child: Text(
                  lowResMobileInset(card.lang, card.code),
                  style: ForgeText.ui(
                    ForgeSize.body,
                    color: c.fg1,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          MobileSecondaryButton(
            key: MobileKeys.printInEnglish,
            label: printInEnglishLabel,
            onPressed: () => onLanguage!(CardLanguage.en),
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
      decoration: BoxDecoration(color: c.wabg),
      child: Text(
        lowResMobileLabel,
        style: ForgeText.ui(ForgeSize.caption, color: c.wa),
      ),
    );
    Widget check(bool on) => SizedBox(
      width: 22,
      child: on ? Icon(ForgeIcons.check, size: 20, color: c.fg1) : null,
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
          border: Border(bottom: BorderSide(color: c.bd)),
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
                  icon: Icon(Icons.chevron_left, size: 26, color: c.fg1),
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
                        ForgeSize.title,
                        color: c.fg1,
                        weight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${card.name} · ${card.code}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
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
                style: ForgeText.ui(ForgeSize.body, color: c.fg1),
              ),
            ),
            Flexible(
              child: Text(
                preferredLanguageHint(preferred),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ForgeText.ui(ForgeSize.body, color: c.fg4),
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
            style: ForgeText.ui(
              ForgeSize.caption,
              color: c.fg4,
              weight: FontWeight.w700,
            ),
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
                  style: ForgeText.ui(ForgeSize.body, color: c.fg3),
                ),
              ),
              Text('·', style: ForgeText.ui(ForgeSize.body, color: c.fg4)),
              Text(
                languagesRetryLabel,
                style: ForgeText.ui(ForgeSize.body, color: c.fg1),
              ),
            ],
          )
        else if (langs == null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Text(
              languagesLoading,
              style: ForgeText.ui(ForgeSize.body, color: c.fg4),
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
                    style: ForgeText.mono(ForgeSize.caption, color: c.fg2),
                  ),
                ),
                Expanded(
                  child: Text(
                    l.language.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(ForgeSize.body, color: c.fg1),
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
        ? Text(
            singleCopyLabel,
            style: ForgeText.ui(ForgeSize.body, color: c.fg3),
          )
        : Row(
            spacing: 10,
            children: [
              Flexible(
                child: Text(
                  applyToLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(ForgeSize.body, color: c.fg3),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: c.sf,
                  border: Border.all(color: c.bd),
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
                          vertical: BorderSide(color: c.bd),
                        ),
                      ),
                      child: Text(
                        '$n',
                        style: ForgeText.mono(
                          ForgeSize.body,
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
                  style: ForgeText.ui(ForgeSize.body, color: c.fg3),
                ),
              ),
            ],
          );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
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
              style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
            ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, List<ArtworkVariant>? variants) {
    final c = ForgeColors.of(context);
    const padding = EdgeInsets.fromLTRB(16, 14, 16, 0);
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
            itemBuilder: (_, _) => const Align(
              alignment: Alignment.topLeft,
              child: SkeletonTile.printing(width: 136, height: 190),
            ),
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
                Icon(ForgeIcons.alert, size: 16, color: c.fg3),
                Text(
                  printingsFailedMeta,
                  style: ForgeText.ui(ForgeSize.body, color: c.fg3),
                ),
                Text('·', style: ForgeText.ui(ForgeSize.body, color: c.fg3)),
                GestureDetector(
                  key: MobileKeys.sheetRetry,
                  onTap: onRetry,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      retryLabel,
                      style: ForgeText.ui(ForgeSize.body, color: c.fg1)
                          .copyWith(
                            decoration: TextDecoration.underline,
                            decorationColor: c.fg1,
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
        final carriedGroups = <CardKey, List<PreviewCard>>{};
        if (_splittable && groups.fold(0, (n, g) => n + g.qty) > 1) {
          for (final g in groups) {
            carried.update(
              g.variantKey,
              (n) => n + g.qty,
              ifAbsent: () => g.qty,
            );
            carriedGroups.putIfAbsent(g.variantKey, () => []).add(g);
          }
        }
        List<String>? carriedLabels(CardKey key) {
          final on = carriedGroups[key];
          if (on == null || on.length < 2) return null;
          return [for (final g in on) '×${g.qty} ${g.lang.tag}'];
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
        // FT-077 : « Importer », les designs de la carte, puis Scryfall ;
        // FT-102 : les tuiles de la bande desktop (136 × 190).
        final designs = _designable
            ? preview.designsFor(card!.identity)
            : const <Design>[];
        final lead = <Widget>[
          if (_designable)
            Align(
              alignment: Alignment.topLeft,
              child: BandImportTile(
                boxKey: MobileKeys.importDesign,
                hint: importMobileHint,
                onTap: onImportDesign!,
              ),
            ),
          for (final d in designs)
            Align(
              alignment: Alignment.topLeft,
              child: BandDesignTile(
                key: MobileKeys.designTile(d.id),
                design: d,
                thumbnailImage: thumbnailImage,
                selected: card?.design?.id == d.id,
                carried: carried[CardKey('perso-${d.id}')],
                onTap: () => onSelectDesign?.call(d),
              ),
            ),
          if (designs.isNotEmpty)
            Align(
              key: MobileKeys.designsSeparator,
              alignment: Alignment.topCenter,
              child: Container(width: 1, height: 190, color: c.bd),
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
              return Align(
                alignment: Alignment.topLeft,
                child: PrintingTile(
                  key: MobileKeys.variantTile(v.key),
                  variant: v,
                  thumbnailImage: thumbnailImage,
                  carried: carried[v.key],
                  carriedLabels: carriedLabels(v.key),
                  language: language == CardLanguage.en ? null : language,
                  inLanguage: inLanguage,
                  shownLanguage: PrintingStrip.shownLanguage(
                    current: v.key == current,
                    cardLanguage: card!.lang.code,
                    inLanguage: inLanguage,
                    language: language,
                  ),
                  onTap: () => onSelect(v),
                ),
              );
            },
          ),
        );
    }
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
