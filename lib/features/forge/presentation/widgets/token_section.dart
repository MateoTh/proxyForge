import '../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

import '../../domain/models/deck_entry.dart';
import '../../domain/models/related_part.dart';
import '../../domain/token_pairer.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_radius.dart';
import '../theme/forge_text.dart';
import 'card_tile.dart'
    show DfcBadge, ModifiedDot, QtyBadge, ThumbnailImage, TileDropOverlay;
import 'design_tiles.dart' show DashedBorder, DesignDropTarget;
import 'forge_chip.dart';
import 'forge_segmented.dart';
import 'preview_grid.dart';
import 'skeleton.dart';
import 'card_format_scope.dart';
import 'card_fan.dart';
import '../../domain/copy_slots.dart';

/// Section « Jetons » de l'Aperçu (FT-022, maquette `refs/jetons/`) : trait
/// `bd`, en-tête (titre, méta, segmenté Simple face · Recto-verso, liens),
/// grille d'une tuile **par carte à produire** puis une par jeton décoché.
class TokenSection extends StatelessWidget {
  const TokenSection({
    super.key,
    required this.preview,
    required this.thumbnailImage,
    required this.onMode,
    required this.onCheckAll,
    required this.onToggleTile,
    required this.onToggleToken,
    required this.onPairQty,
    required this.onBackAction,
    required this.onOpen,
    this.onDropImage,
    this.onOpenCopy,
    this.onToggleGroup,
    this.onStepGroup,
    this.onDropCopy,
  });

  /// FT-125 : image déposée sur une tranche d'un éventail.
  final void Function(CopyRef ref, String path)? onDropCopy;

  /// FT-125 : tranche d'un éventail (simple face) ; `null` : pas d'éventail.
  final void Function(String groupId, int index)? onOpenCopy;

  /// FT-125 : case d'un éventail.
  final void Function(String groupId, bool enabled)? onToggleGroup;

  /// FT-125 : compteur d'un éventail (+1 / −1).
  final void Function(String groupId, int delta)? onStepGroup;

  /// FT-113 : image déposée sur la tuile d'un jeton (desktop) : il s'ouvre
  /// et le cadrage le vise.
  final void Function(CardKey key, String path)? onDropImage;

  final PreviewState preview;
  final ThumbnailImage thumbnailImage;
  final ValueChanged<bool> onMode;
  final ValueChanged<bool> onCheckAll;
  final void Function(TokenPairing pairing) onToggleTile;
  final void Function(CardKey key) onToggleToken;
  final void Function(TokenPairing pairing, int qty) onPairQty;
  final void Function(CardKey front) onBackAction;
  final void Function(CardKey key) onOpen;

  /// Hauteur du texte sous l'image (FT-099) : nom, ligne de code avec le
  /// compteur, lien d'action, et le débord de la vignette verso.
  static const double captionHeight = 82;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Column(
      key: ForgeKeys.tokenSection,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(context),
        const SizedBox(height: 10),
        _grid(context),
        // FT-099 (J1) : l'aide, hors détection.
        if (!preview.tokensLoading)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text.rich(
              key: ForgeKeys.tokenHint,
              TextSpan(
                style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                children: [
                  TextSpan(text: AppStrings.of(context).tokenHintLead),
                  TextSpan(
                    text: AppStrings.of(context).tokenHintSection,
                    style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
                  ),
                  TextSpan(text: AppStrings.of(context).tokenHintMiddle),
                  TextSpan(
                    text: AppStrings.of(context).tokenHintExample,
                    style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
                  ),
                  TextSpan(text: AppStrings.of(context).tokenHintTail),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _header(BuildContext context) {
    final c = ForgeColors.of(context);
    final duplex = preview.tokenDuplex;
    final meta = duplex
        ? AppStrings.of(context).tokenSectionMeta(
            tokens: preview.tokenCount,
            pairs: preview.tokenPairCount,
            duplex: true,
          )
        : AppStrings.of(context).tokenDetectedMeta(
            preview.tokens.length,
            preview.tokens.where((t) => t.enabled).length,
          );
    final metaStyle = ForgeText.ui(ForgeSize.body, color: c.fg3);
    // FT-099 (J1, J3) : filet haut `bd`, 36 de haut ; en détection, ni
    // segmenté ni liens.
    return Container(
      height: 36,
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.bd)),
      ),
      child: Row(
        spacing: 12,
        children: [
          Text(
            AppStrings.of(context).tokenSectionTitle,
            style: ForgeText.ui(
              ForgeSize.body,
              color: c.fg1,
              weight: FontWeight.w700,
            ),
          ),
          if (preview.tokensLoading)
            Flexible(
              child: Row(
                spacing: 8,
                children: [
                  SpinningLoader(size: 14, color: c.fg3),
                  Flexible(
                    child: Text(
                      AppStrings.of(context).tokenDetecting,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: metaStyle,
                    ),
                  ),
                ],
              ),
            )
          else ...[
            Flexible(
              child: Text(
                meta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: metaStyle,
              ),
            ),
            const Spacer(),
            ForgeSegmented<TokenMode>(
              values: TokenMode.values,
              selected: duplex ? TokenMode.duplex : TokenMode.single,
              label: AppStrings.of(context).tokenModeLabel,
              height: 28,
              onChanged: (m) => onMode(m == TokenMode.duplex),
            ),
            _Link(
              key: ForgeKeys.tokenCheckAll,
              label: AppStrings.of(context).tokenCheckAllLabel,
              onTap: () => onCheckAll(true),
            ),
            _Link(
              key: ForgeKeys.tokenUncheckAll,
              label: AppStrings.of(context).tokenUncheckAllLabel,
              onTap: () => onCheckAll(false),
            ),
          ],
        ],
      ),
    );
  }

  /// FT-125 : en simple face, un éventail par jeton dès 2 exemplaires (une
  /// case et un compteur), une tuile pour un exemplaire ; les jetons
  /// décochés après les cochés.
  Widget _fans(BuildContext context) {
    final ids = <String>[];
    for (final t in preview.tokens) {
      if (!ids.contains(t.card.groupId)) ids.add(t.card.groupId);
    }
    bool on(String id) =>
        preview.tokens.any((t) => t.card.groupId == id && t.enabled);
    final ordered = [...ids.where(on), ...ids.where((id) => !on(id))];
    final open = preview.open;
    return LayoutBuilder(
      builder: (context, constraints) {
        const columnGap = PreviewGrid.columnGap;
        final inner = constraints.maxWidth - 12;
        final columns =
            ((inner + columnGap) / (PreviewGrid.minTileWidth + columnGap))
                .floor()
                .clamp(1, 12);
        final tileWidth = (inner - columnGap * (columns - 1)) / columns;
        final tileHeight = tileWidth / CardFormatScope.of(context).aspectRatio;
        final items = <Widget>[];
        for (final id in ordered) {
          final enabled = on(id);
          final slots = preview.slotsOf(id);
          if (slots.isEmpty) {
            final t = preview.tokens.firstWhere((t) => t.card.groupId == id);
            final pairing = TokenPairing(front: t.key, back: null, qty: 1);
            items.add(
              SizedBox(
                width: tileWidth,
                height: tileHeight + captionHeight,
                child: TokenTile(
                  key: ValueKey('token-${ForgeKeys.tokenTile(t.key, null)}'),
                  front: t.card,
                  qty: t.card.qty,
                  enabled: t.enabled,
                  open: open == t.key,
                  kind: t.kind,
                  duplex: false,
                  thumbnailImage: thumbnailImage,
                  onToggle: t.enabled
                      ? () => onToggleTile(pairing)
                      : () => onToggleToken(t.key),
                  onQty: t.enabled
                      ? (qty) => onPairQty(
                          TokenPairing(
                            front: t.key,
                            back: null,
                            qty: t.card.qty,
                          ),
                          qty,
                        )
                      : null,
                  onOpen: onOpen,
                  onDropImage: onDropImage,
                ),
              ),
            );
            continue;
          }
          final copies = [for (final a in slots) preview.groupForArt(id, a)!];
          final n = copies.length;
          final natural = tileWidth + PreviewGrid.fanStep * (n - 1);
          final step = natural <= inner + 0.5
              ? PreviewGrid.fanStep
              : ((inner - tileWidth) / (n - 1)).clamp(2.0, PreviewGrid.fanStep);
          final width = tileWidth + step * (n - 1);
          final lines = CopySlots.lines(slots);
          // FT-125 (retour d'essai) : le badge ×N dit le nombre.
          final legend = lines.length == 1
              ? _artCode(copies.first)
              : splitCodesLegend([
                  for (final l in lines)
                    (
                      qty: l.qty,
                      code: _artCode(preview.groupForArt(id, l.art)!),
                    ),
                ]);
          final ref = preview.openCopyRef;
          final undo = preview.undo;
          items.add(
            // FT-125 (retour d'essai) : l'éventail prend sa largeur réelle.
            SizedBox(
              width: width,
              height: tileHeight + captionHeight,
              child: TokenFan(
                groupId: id,
                name: copies.first.name,
                copies: copies,
                width: width,
                tileWidth: tileWidth,
                tileHeight: tileHeight,
                step: step,
                legend: legend,
                enabled: enabled,
                openIndex: ref?.groupId == id ? ref!.index : null,
                modified: preview.cardModified(id),
                flashToken:
                    undo != null &&
                        undo.kind == PreviewUndoKind.appliedToAll &&
                        ref?.groupId == id
                    ? undo
                    : null,
                thumbnailImage: thumbnailImage,
                onOpen: onOpenCopy == null ? null : (i) => onOpenCopy!(id, i),
                onToggle: () => onToggleGroup?.call(id, !enabled),
                onStep: enabled && onStepGroup != null
                    ? (delta) => onStepGroup!(id, delta)
                    : null,
                onDrop: onDropCopy == null
                    ? null
                    : (i, path) => onDropCopy!(CopyRef(id, i), path),
              ),
            ),
          );
        }
        if (preview.tokensLoading) {
          for (var i = 0; i < 2; i++) {
            items.add(
              SizedBox(
                width: tileWidth,
                height: tileHeight + captionHeight,
                child: const SkeletonTile.grid(),
              ),
            );
          }
        }
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Wrap(
            spacing: columnGap,
            runSpacing: PreviewGrid.rowGap,
            children: items,
          ),
        );
      },
    );
  }

  Widget _grid(BuildContext context) {
    if (!preview.tokenDuplex && onOpenCopy != null) return _fans(context);
    final open = preview.open;
    final tiles = <Widget>[
      for (final pairing in preview.tokenPairings)
        if (preview.cardFor(pairing.front) case final front?)
          TokenTile(
            key: ValueKey(
              'token-${ForgeKeys.tokenTile(pairing.front, pairing.back)}',
            ),
            front: front,
            back: pairing.back == null ? null : preview.cardFor(pairing.back!),
            qty: pairing.qty,
            enabled: true,
            open:
                open != null && (open == pairing.front || open == pairing.back),
            kind: preview.tokenFor(pairing.front)?.kind ?? CardKind.token,
            duplex: preview.tokenDuplex,
            thumbnailImage: thumbnailImage,
            onToggle: () => onToggleTile(pairing),
            onQty: (qty) => onPairQty(pairing, qty),
            onBackAction: () => onBackAction(pairing.front),
            onOpen: onOpen,
            onDropImage: onDropImage,
          ),
      for (final t in preview.tokens)
        if (!t.enabled)
          TokenTile(
            key: ValueKey('token-${ForgeKeys.tokenTile(t.key, null)}'),
            front: t.card,
            qty: t.card.qty,
            enabled: false,
            open: open == t.key,
            kind: t.kind,
            duplex: preview.tokenDuplex,
            thumbnailImage: thumbnailImage,
            onToggle: () => onToggleToken(t.key),
            onOpen: onOpen,
            onDropImage: onDropImage,
          ),
      if (preview.tokensLoading) ...[
        const SkeletonTile.grid(),
        const SkeletonTile.grid(),
      ],
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        const columnGap = PreviewGrid.columnGap;
        final columns =
            ((width + columnGap) / (PreviewGrid.minTileWidth + columnGap))
                .floor()
                .clamp(1, 12);
        final tileWidth = (width - columnGap * (columns - 1)) / columns;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: PreviewGrid.rowGap,
            crossAxisSpacing: columnGap,
            mainAxisExtent:
                tileWidth / CardFormatScope.of(context).aspectRatio +
                captionHeight,
          ),
          itemCount: tiles.length,
          itemBuilder: (context, i) => tiles[i],
        );
      },
    );
  }
}

class _Link extends StatelessWidget {
  const _Link({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Text(
          label,
          style: ForgeText.ui(ForgeSize.body, color: c.fg1).copyWith(
            decoration: TextDecoration.underline,
            decorationColor: c.fg1,
          ),
        ),
      ),
    );
  }
}

/// Tuile d'une carte de jetons (FT-099, J1, J2, J4) : recto (et vignette
/// verso pour une paire), case `ink` / `paper`, `×n`, nom, ligne de code avec
/// le compteur, action sur le dos. FT-025 : un clic sur la vignette
/// **retourne** la carte ; le clic sur la grande image ouvre les impressions
/// de la face affichée.
class TokenTile extends StatefulWidget {
  const TokenTile({
    super.key,
    required this.front,
    this.back,
    required this.qty,
    required this.enabled,
    this.open = false,
    required this.kind,
    required this.duplex,
    required this.thumbnailImage,
    required this.onToggle,
    this.onQty,
    this.onBackAction,
    required this.onOpen,
    this.onDropImage,
    this.touch = false,
  });

  /// FT-113 : dépôt d'une image sur la tuile (desktop) ; vise la face
  /// affichée en grand.
  final void Function(CardKey key, String path)? onDropImage;

  /// FT-103 (MB11) : variante tactile du mobile, compteur 36 à cases de 36,
  /// case cliquable sur 44, lien du dos sur 40 de haut.
  final bool touch;

  /// Hauteur du texte sous l'image en variante tactile : nom, ligne du
  /// compteur, puis le lien du dos ou la note s'il y en a.
  static double touchCaptionHeight({required bool withLink}) =>
      6 + 62 + (withLink ? 40 : 0);

  final PreviewCard front;
  final PreviewCard? back;
  final int qty;
  final bool enabled;

  /// Le jeton ouvert (panneau des impressions) : filet orange.
  final bool open;
  final CardKind kind;
  final bool duplex;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onToggle;
  final ValueChanged<int>? onQty;
  final VoidCallback? onBackAction;

  /// Impressions de la face affichée en grand.
  final void Function(CardKey key) onOpen;

  String get tileId => ForgeKeys.tokenTile(front.key, back?.key);

  @override
  State<TokenTile> createState() => _TokenTileState();
}

class _TokenTileState extends State<TokenTile> {
  bool _hoverBack = false;

  /// Le dos est affiché en grand (FT-025).
  bool _flipped = false;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final w = widget;
    final tile = w.tileId;
    final opacity = w.enabled ? 1.0 : .4;
    final hasBack = w.back != null;
    final actionLabel = !w.duplex || !w.enabled
        ? null
        : hasBack
        ? AppStrings.of(context).changeBackLabel
        : w.front.dfc
        ? null
        : AppStrings.of(context).addBackLabel;
    final note = w.duplex && w.enabled && !hasBack && w.front.dfc
        ? AppStrings.of(context).alreadyDuplexLabel
        : null;
    final chip = AppStrings.of(context).tokenKindLabel(w.kind);
    final modified = w.front.modified || (w.back?.modified ?? false);
    final flipped = _flipped && hasBack;
    final big = flipped ? w.back! : w.front;
    final small = flipped ? w.front : w.back;
    final name = small == null ? big.name : tokenPairText(big.name, small.name);
    // J4 : la vignette verso déborde de 8 sous l'image.
    final top = small == null ? 0.0 : 6.0;
    final touch = w.touch;
    final rowTop = top + (touch ? 24 : 15);
    final linkTop = top + (touch ? 62 : 46);
    final linkHeight = touch ? 40.0 : 22.0;
    final noteTop = top + (touch ? 66 : 48);
    final pair = w.back != null;
    // FT-025 : les codes restent recto / verso quand la carte est retournée.
    final codes = w.back == null
        ? cardCode(w.front.set, w.front.number)
        : tokenPairCodes(
            cardCode(w.front.set, w.front.number),
            cardCode(w.back!.set, w.back!.number),
          );
    final codeStyle = ForgeText.mono(
      ForgeSize.caption,
      color: c.fg3,
    ).copyWith(height: pair ? 1 : null);
    // FT-113 : une face perso montre le nom de son design à la place du
    // code (la puce Perso est sur l'image) ; une face dont l'image manque
    // garde son code, en `wa`. Une ligne par face : un nom long s'ellipse
    // sans replier la paire.
    final faces = [w.front, ?w.back];
    final dressed = faces.any(
      (f) => f.design != null || f.missingDesign != null,
    );
    Widget faceLine(PreviewCard f) => Text(
      f.design?.name ?? cardCode(f.set, f.number),
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      style: f.missingDesign == null
          ? codeStyle
          : codeStyle.copyWith(color: c.wa),
    );

    // Codes, nature et point modifiée (sans clic : les zones du compteur et
    // le lien passent).
    final details = IgnorePointer(
      child: Row(
        spacing: 6,
        children: [
          // Paire : les deux codes l'un sous l'autre, lignes serrées, à côté
          // du compteur.
          Flexible(
            child: dressed
                ? Column(
                    key: ForgeKeys.tokenCodes(tile),
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [for (final f in faces) faceLine(f)],
                  )
                : Text(
                    codes,
                    key: ForgeKeys.tokenCodes(tile),
                    maxLines: pair ? 2 : 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: codeStyle,
                  ),
          ),
          ?(chip == null ? null : Flexible(child: ForgeChip(chip))),
          if (modified) const ModifiedDot(),
        ],
      ),
    );
    final link = actionLabel == null
        ? null
        : MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              key: ForgeKeys.tokenBackAction(tile),
              onTap: w.onBackAction,
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                height: linkHeight,
                child: Align(
                  alignment: Alignment.centerLeft,
                  widthFactor: 1,
                  child: Text(
                    actionLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(ForgeSize.body, color: c.fg1).copyWith(
                      decoration: TextDecoration.underline,
                      decorationColor: c.fg1,
                    ),
                  ),
                ),
              ),
            ),
          );
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            // FT-113 (M5) : image perso manquante de la face affichée,
            // tirets `wa` à 2 px.
            if (big.missingDesign != null)
              Positioned(
                left: -3,
                top: -3,
                right: -3,
                bottom: -3,
                child: CustomPaint(
                  foregroundPainter: DashedBorder(color: c.wa),
                ),
              ),
            // FT-099 : pas de filet au repos ; jeton ouvert : filet 2 `pr`.
            if (w.open)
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
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                key: ForgeKeys.tokenImage(tile),
                onTap: () => w.onOpen(big.key),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(ForgeRadius.card),
                  child: AspectRatio(
                    aspectRatio: CardFormatScope.of(context).aspectRatio,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ColoredBox(color: c.sf2),
                        _thumb(big, opacity),
                        if (w.enabled && w.qty > 1)
                          Positioned(
                            top: 6,
                            right: 6,
                            child: QtyBadge(
                              key: ForgeKeys.tokenQty(tile),
                              qty: w.qty,
                            ),
                          ),
                        // FT-029 : cible élargie depuis le coin.
                        Positioned(
                          top: 0,
                          left: 0,
                          child: _Checkbox(
                            key: ForgeKeys.tokenCheckbox(tile),
                            checked: w.enabled,
                            onTap: w.onToggle,
                            size: touch ? 44 : 32,
                          ),
                        ),
                        // FT-113 (M4) : la face affichée porte un design.
                        if (w.front.dfc || big.design != null)
                          Positioned(
                            bottom: 6,
                            left: 6,
                            child: Row(
                              spacing: 4,
                              children: [
                                if (w.front.dfc) const DfcBadge(),
                                if (big.design != null)
                                  ForgeChip(
                                    AppStrings.of(context).persoLabel,
                                    key: ForgeKeys.tokenPerso(tile),
                                    tone: ForgeChipTone.inv,
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (small case final smallCard?)
              Positioned.fill(
                child: Align(
                  alignment: Alignment.bottomRight,
                  child: Transform.translate(
                    offset: const Offset(8, 8),
                    child: FractionallySizedBox(
                      widthFactor: .4,
                      // La vignette retourne la carte (FT-025) ; l'icône de
                      // retournement n'apparaît qu'au survol.
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        onEnter: (_) => setState(() => _hoverBack = true),
                        onExit: (_) => setState(() => _hoverBack = false),
                        child: GestureDetector(
                          key: ForgeKeys.tokenFlip(tile),
                          onTap: () => setState(() => _flipped = !_flipped),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                ForgeRadius.card,
                              ),
                              border: Border.all(color: c.bg, width: 2),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                ForgeRadius.card,
                              ),
                              child: AspectRatio(
                                aspectRatio: CardFormatScope.of(context)
                                    .aspectRatio,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    ColoredBox(color: c.sf2),
                                    _thumb(smallCard, opacity),
                                    if (_hoverBack)
                                      Center(
                                        child: Container(
                                          width: 22,
                                          height: 22,
                                          alignment: Alignment.center,
                                          color: c.paper,
                                          child: Icon(
                                            ForgeIcons.dfc,
                                            size: 13,
                                            color: c.ink,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        // FT-099 : légende posée à plat (nom, ligne de code, lien) pour que
        // les zones de clic du compteur (28 × 36, FT-029) débordent de la
        // ligne de 22 sans agrandir la tuile.
        SizedBox(
          height: touch
              ? TokenTile.touchCaptionHeight(
                      withLink: actionLabel != null || note != null,
                    ) -
                    6 +
                    top
              : TokenSection.captionHeight - 6,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                top: top,
                left: 0,
                right: 0,
                height: 20,
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(ForgeSize.body, color: c.fg1),
                ),
              ),
              if (actionLabel != null)
                Positioned(
                  top: linkTop,
                  left: 0,
                  height: linkHeight,
                  child: link!,
                ),
              if (note != null)
                Positioned(
                  top: noteTop,
                  left: 0,
                  right: 0,
                  child: Text(
                    note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                  ),
                ),
              // Au-dessus : les zones de clic du compteur passent devant le
              // lien.
              Positioned(
                top: rowTop,
                left: 0,
                right: 0,
                height: _Stepper.hitHeight,
                child: Row(
                  spacing: 6,
                  children: [
                    Expanded(child: details),
                    _Stepper(
                      tile: tile,
                      qty: w.qty,
                      onQty: w.enabled ? w.onQty : null,
                      touch: touch,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
    // FT-113 : dépôt d'une image (desktop), comme la tuile de carte.
    final onDrop = w.onDropImage;
    if (onDrop == null || touch) return column;
    return DesignDropTarget(
      dropKey: ForgeKeys.tokenDrop(tile),
      onImage: (path) => onDrop(big.key, path),
      overlay: (context) =>
          TileDropOverlay(AppStrings.of(context).dropOnTileLabel(big.name)),
      child: column,
    );
  }

  Widget _thumb(PreviewCard card, double opacity) {
    // FT-113 (M5) : pas de vignette quand l'image perso manque.
    if (card.missingDesign != null) {
      return Center(
        child: Icon(
          ForgeIcons.imageOff,
          size: 22,
          color: ForgeColors.of(context).wa,
        ),
      );
    }
    final url = card.thumbnailUrl;
    if (url == null) return const SizedBox.shrink();
    return Opacity(
      opacity: opacity,
      child: Image(
        image: widget.thumbnailImage(url),
        fit: BoxFit.cover,
        frameBuilder: (context, child, frame, wasSync) =>
            frame == null && !wasSync
            ? const SkeletonBox(radius: ForgeRadius.none)
            : child,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    );
  }
}

/// Case 18 × 18 posée sur l'image (FT-099, J1) : filet 1,5 `ink`, fond
/// `paper` ; cochée : fond `ink`, coche `paper`. Le visuel reste à 6 / 6, la
/// zone de clic couvre 32 × 32 (FT-029).
class _Checkbox extends StatelessWidget {
  const _Checkbox({
    super.key,
    required this.checked,
    required this.onTap,
    this.size = 32,
  });

  final bool checked;
  final VoidCallback onTap;

  /// Zone de clic (32 ; 44 en tactile, FT-103).
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: size,
        height: size,
        child: Padding(
          padding: const EdgeInsets.only(top: 6, left: 6),
          child: Align(
            alignment: Alignment.topLeft,
            child: Container(
              width: 18,
              height: 18,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: checked ? c.ink : c.paper,
                border: Border.all(color: c.ink, width: 1.5),
              ),
              child: checked
                  ? Icon(ForgeIcons.check, size: 12, color: c.paper)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// Compteur `− n +` sous l'image (FT-099, J1) : 22 de haut, filet `bd`,
/// cases de 22 séparées d'un filet ; `−` grisé à 1 ; sans [onQty] (jeton
/// décoché) : grisé, sans action. FT-029 : zones de clic de 28 × 36 aux deux
/// bouts, invisibles, débordant de 7 au-dessus et au-dessous.
class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.tile,
    required this.qty,
    required this.onQty,
    this.touch = false,
  });

  static const double hitHeight = 36;
  static const double hitWidth = 28;

  final String tile;
  final int qty;
  final ValueChanged<int>? onQty;

  /// FT-103 : 36 de haut, cases de 36, zones de clic égales aux cases.
  final bool touch;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final canMinus = qty > 1 && onQty != null;
    final canPlus = onQty != null;
    final cell = touch ? hitHeight : 22.0;
    Widget glyph(IconData icon, bool active) => SizedBox(
      width: cell,
      child: Icon(icon, size: touch ? 16 : 12, color: active ? c.fg1 : c.fg3),
    );
    Widget hit(Key key, bool active, VoidCallback onTap) => MouseRegion(
      cursor: active ? SystemMouseCursors.click : MouseCursor.defer,
      child: GestureDetector(
        key: key,
        behavior: HitTestBehavior.opaque,
        onTap: active ? onTap : null,
        child: SizedBox(width: touch ? cell : hitWidth, height: hitHeight),
      ),
    );
    final divider = VerticalDivider(width: 1, thickness: 1, color: c.bd);
    return SizedBox(
      key: ForgeKeys.tokenStepper(tile),
      height: hitHeight,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            height: cell,
            decoration: BoxDecoration(border: Border.all(color: c.bd)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                glyph(ForgeIcons.minus, canMinus),
                divider,
                ConstrainedBox(
                  constraints: BoxConstraints(minWidth: cell),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        '$qty',
                        style: touch
                            ? ForgeText.mono(
                                ForgeSize.body,
                                color: onQty == null ? c.fg3 : c.fg1,
                              )
                            : ForgeText.mono(
                                ForgeSize.caption,
                                color: onQty == null ? c.fg3 : c.fg1,
                              ),
                      ),
                    ),
                  ),
                ),
                divider,
                glyph(ForgeIcons.plus, canPlus),
              ],
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            child: hit(
              ForgeKeys.tokenMinus(tile),
              canMinus,
              () => onQty!(qty - 1),
            ),
          ),
          Positioned(
            right: 0,
            top: 0,
            child: hit(
              ForgeKeys.tokenPlus(tile),
              canPlus,
              () => onQty!(qty + 1),
            ),
          ),
        ],
      ),
    );
  }
}

/// Code d'un art dans la légende d'un éventail (FT-122) : le design, ou le
/// code de l'impression.
String _artCode(PreviewCard card) => card.design?.name ?? card.code;

/// FT-125 : l'éventail d'un jeton en simple face (maquette H6), avec une
/// case et un compteur pour tous ses exemplaires ; FT-126 : [touch] pour le
/// téléphone (case de 44, compteur tactile).
class TokenFan extends StatelessWidget {
  const TokenFan({
    super.key,
    this.touch = false,
    required this.groupId,
    required this.name,
    required this.copies,
    required this.width,
    required this.tileWidth,
    required this.tileHeight,
    required this.step,
    required this.legend,
    required this.enabled,
    required this.openIndex,
    required this.modified,
    required this.flashToken,
    required this.thumbnailImage,
    required this.onOpen,
    required this.onToggle,
    required this.onStep,
    required this.onDrop,
  });

  final String groupId;
  final String name;
  final List<PreviewCard> copies;
  final double width;
  final double tileWidth;
  final double tileHeight;
  final double step;
  final String legend;
  final bool enabled;
  final int? openIndex;
  final bool modified;
  final Object? flashToken;
  final ThumbnailImage thumbnailImage;
  final void Function(int index)? onOpen;
  final VoidCallback onToggle;
  final ValueChanged<int>? onStep;
  final void Function(int index, String path)? onDrop;
  final bool touch;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final tile = ForgeKeys.tokenFanTile(groupId);
    final n = copies.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        SizedBox(
          width: width,
          height: tileHeight,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Opacity(
                opacity: enabled ? 1 : .4,
                child: CardFan(
                  groupId: groupId,
                  name: name,
                  copies: copies,
                  start: 0,
                  total: n,
                  tileWidth: tileWidth,
                  offset: step,
                  thumbnailImage: thumbnailImage,
                  legend: legend,
                  openIndex: openIndex,
                  modified: modified,
                  caption: false,
                  flashToken: flashToken,
                  onOpen: onOpen,
                  onDropImage: onDrop,
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                child: _Checkbox(
                  key: ForgeKeys.tokenCheckbox(tile),
                  checked: enabled,
                  onTap: onToggle,
                  size: touch ? 44 : 32,
                ),
              ),
            ],
          ),
        ),
        // La légende prend toute la largeur des cases de l'éventail.
        SizedBox(
          width: double.infinity,
          height: TokenSection.captionHeight - 6,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 20,
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(ForgeSize.body, color: c.fg1),
                ),
              ),
              Positioned(
                top: 15,
                left: 0,
                right: 0,
                height: _Stepper.hitHeight,
                child: Row(
                  spacing: 6,
                  children: [
                    Expanded(
                      child: IgnorePointer(
                        child: Text(
                          legend,
                          key: ForgeKeys.tokenCodes(tile),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ForgeText.mono(
                            ForgeSize.caption,
                            color: c.fg3,
                          ),
                        ),
                      ),
                    ),
                    _Stepper(
                      tile: tile,
                      qty: n,
                      onQty: onStep == null ? null : (q) => onStep!(q - n),
                      touch: touch,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
