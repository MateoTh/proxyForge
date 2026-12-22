import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';

import '../../../../l10n/app_strings.dart';
import '../../domain/models/card_face.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/mpc/mpc_filters.dart';
import '../../domain/mpc/mpc_image.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../motion/category_motion.dart';
import '../motion/motion_value.dart';
import '../motion/tile_hover.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_motion.dart';
import '../theme/forge_radius.dart';
import '../theme/forge_text.dart';
import 'art_category.dart';
import 'band_tile_size.dart';
import 'card_tile.dart' show ThumbnailImage;
import 'design_tiles.dart' show DashedBorder;
import 'filter_controls.dart';
import 'forge_buttons.dart';
import 'forge_chip.dart';
import 'forge_segmented.dart';
import 'printing_tile.dart' show ApplyAllButton;
import 'skeleton.dart';
import 'sticky_header_sliver.dart';
import 'zoom_button.dart';

/// Les gestes de la section « MPC Autofill » (FT-138).
class MpcActions {
  const MpcActions({
    required this.onToggle,
    required this.onRetry,
    required this.onFace,
    required this.onFilters,
    required this.onMore,
    required this.onApply,
    required this.onApplyAll,
    required this.onZoom,
    required this.onRetryThumbnail,
    required this.thumbnailsRefused,
  });

  final VoidCallback onToggle;
  final VoidCallback onRetry;
  final ValueChanged<FaceSide> onFace;
  final ValueChanged<MpcFilters> onFilters;
  final VoidCallback onMore;
  final ValueChanged<MpcImage> onApply;
  final ValueChanged<MpcImage> onApplyAll;

  /// La loupe : agrandit sans appliquer.
  final ValueChanged<MpcImage> onZoom;
  final ValueChanged<Uri> onRetryThumbnail;

  /// Google refuse les vignettes : plus de « Réessayer ».
  final bool Function() thumbnailsRefused;
}

/// La face [side] de [card] porte-t-elle déjà [image] ?
bool wearsMpc(PreviewCard card, FaceSide side, MpcImage image) =>
    (side == FaceSide.back ? card.mpcBack : card.mpc)?.id == image.id;

/// La carte ouverte a deux faces à chercher : Recto · Verso.
bool mpcTwoFaces(PreviewState preview) =>
    (preview.openCard?.mpcNames.length ?? 0) > 1;

/// Hauteur de la ligne de filtres et de l'écart avec les vignettes.
const double _filtersHeight = 40;

/// FT-138 : la section dépliée, en sliver de la bande — en-tête et filtres
/// qui suivent le défilement, vignettes construites à la demande.
class MpcSectionSliver extends StatefulWidget {
  const MpcSectionSliver({
    super.key,
    required this.preview,
    required this.thumbnailImage,
    required this.actions,
    required this.fold,
    required this.inset,
    this.applyAllLabel,
  });

  final PreviewState preview;
  final ThumbnailImage thumbnailImage;
  final MpcActions actions;
  final CategoryFold fold;
  final double inset;

  /// « Aux 4 » ; `null` : un seul exemplaire.
  final String? applyAllLabel;

  @override
  State<MpcSectionSliver> createState() => _MpcSectionSliverState();
}

class _MpcSectionSliverState extends State<MpcSectionSliver> {
  PreviewState get preview => widget.preview;
  MpcActions get actions => widget.actions;
  CategoryFold get fold => widget.fold;

  @override
  void initState() {
    super.initState();
    // Ouverte d'un clic (et non déjà ouverte) : après une longue liste
    // d'impressions, elle s'ouvrirait hors de l'écran.
    if (fold.moving && !fold.folded) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
    }
  }

  @override
  void didUpdateWidget(MpcSectionSliver old) {
    super.didUpdateWidget(old);
    final before = old.preview.mpc!;
    final now = preview.mpc!;
    if (before.filters != now.filters || before.face != now.face) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _rewind());
    }
  }

  /// D'autres images, ou un autre ordre : on repart de la première.
  void _rewind() {
    if (!mounted) return;
    final position = Scrollable.of(context).position;
    final start = StickyHeaderSliver.startOffset(context)
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    if (position.pixels > start) position.jumpTo(start);
  }

  /// Le moins de défilement qui montre l'en-tête en entier.
  void _reveal() {
    if (!mounted) return;
    final position = Scrollable.of(context).position;
    final target = StickyHeaderSliver.revealOffset(
      context,
      from: position.pixels,
    ).clamp(position.minScrollExtent, position.maxScrollExtent);
    if (target == position.pixels) return;
    if (ForgeMotion.reducedOf(context)) return position.jumpTo(target);
    position.animateTo(
      target,
      duration: ForgeMotion.categoryWidth,
      curve: ForgeMotion.curve,
    );
  }

  @override
  Widget build(BuildContext context) {
    final section = preview.mpc!;
    final header = MpcHeader(preview: preview, actions: actions, fold: fold);
    final top = categoryTitleHeight + (header.hasControls ? _filtersHeight : 0);
    return StickyHeaderSliver(
      inset: widget.inset,
      header: header,
      body: SliverOpacity(
        opacity: fold.tilesOpacity,
        sliver: switch (section.load) {
          MpcLoad.idle || MpcLoad.loading => _box(top, [
            for (var i = 0; i < 8; i++)
              SkeletonTile.printing(
                width: BandTileSize.of(context).width,
                height: BandTileSize.of(context).height,
              ),
          ]),
          _ => switch (MpcMessage.of(
            context,
            preview: preview,
            actions: actions,
            button: ForgeSecondaryButton.new,
          )) {
            final message? => _box(top, [message]),
            null => _images(context, top),
          },
        },
      ),
    );
  }

  Widget _images(BuildContext context, double top) {
    final strings = AppStrings.of(context);
    final section = preview.mpc!;
    final card = preview.openCard!;
    final shown = preview.mpcShown;
    final page = shown.take(section.limit).toList();
    final more = shown.length > page.length;
    final groups = preview.groupOf(card.groupId);
    return SliverList.builder(
      itemCount: page.length + (more ? 1 : 0),
      itemBuilder: (context, i) => Align(
        alignment: Alignment.topLeft,
        child: Padding(
          padding: EdgeInsets.only(left: i == 0 ? 0 : 14, top: top),
          child: i == page.length
              ? MpcMoreTile(
                  count: strings.mpcMoreCount(page.length, shown.length),
                  onTap: actions.onMore,
                )
              : MpcTile(
                  key: ForgeKeys.mpcTile(page[i].id),
                  image: page[i],
                  thumbnailImage: widget.thumbnailImage,
                  selected: wearsMpc(card, section.face, page[i]),
                  onTap: () => actions.onApply(page[i]),
                  applyAllLabel:
                      groups.every((g) => wearsMpc(g, section.face, page[i]))
                      ? null
                      : widget.applyAllLabel,
                  onApplyAll: () => actions.onApplyAll(page[i]),
                  onZoom: () => actions.onZoom(page[i]),
                  onRetry: () =>
                      actions.onRetryThumbnail(page[i].art.thumbnailUrl),
                  canRetry: () => !actions.thumbnailsRefused(),
                ),
        ),
      ),
    );
  }

  static Widget _box(double top, List<Widget> children) => SliverToBoxAdapter(
    child: Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: EdgeInsets.only(top: top),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: children,
        ),
      ),
    ),
  );
}

/// La ligne de titre (nombre, source, rappel) et la ligne de filtres.
class MpcHeader extends StatelessWidget {
  const MpcHeader({
    super.key,
    required this.preview,
    required this.actions,
    required this.fold,
    this.inBox = false,
  });

  final PreviewState preview;
  final MpcActions actions;
  final CategoryFold fold;

  /// Pendant la fin du repli, l'en-tête est dans [CategoryFoldBox], qui
  /// dessine le chevron.
  final bool inBox;

  MpcSection get _section => preview.mpc!;

  bool get _twoFaces => mpcTwoFaces(preview);

  bool get _loading =>
      _section.load == MpcLoad.idle || _section.load == MpcLoad.loading;

  bool get _ready => _section.load == MpcLoad.ready;

  /// Une deuxième ligne : le message de recherche, ou les filtres ; sans
  /// image il ne reste que le choix de la face.
  bool get hasControls =>
      _loading || (_ready && (preview.mpcImages.isNotEmpty || _twoFaces));

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final strings = AppStrings.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Opacity(
          opacity: 1 - fold.strip,
          child: CategoryTitle(
            title: strings.mpcTitle,
            count: _ready ? strings.mpcNumber(preview.mpcShown.length) : null,
            busy: _loading ? strings.mpcSearchingMeta : null,
            note: '${strings.mpcSource} · ${strings.mpcReminder}',
            toggleKey: ForgeKeys.categoryToggle(ArtCategory.mpc),
            onToggle: actions.onToggle,
            showChevron: !fold.moving || !inBox,
            chevronTurns: !inBox && fold.moving ? fold.chevron / 2 : 0,
            chevronKey: !inBox && fold.moving
                ? ForgeKeys.categoryChevron(ArtCategory.mpc)
                : null,
          ),
        ),
        if (hasControls) ...[
          const SizedBox(height: categoryTitleHeight - 20),
          Opacity(
            opacity: fold.tilesOpacity,
            child: SizedBox(
              height: 28,
              child: _loading
                  ? Align(
                      alignment: Alignment.centerLeft,
                      widthFactor: 1,
                      child: Text(
                        strings.mpcSearching,
                        style: ForgeText.ui(ForgeSize.body, color: c.fg2),
                      ),
                    )
                  : MpcControls(
                      section: _section,
                      images: preview.mpcImages,
                      shown: preview.mpcShown.length,
                      twoFaces: _twoFaces,
                      actions: actions,
                    ),
            ),
          ),
        ],
      ],
    );
  }
}

enum _Menu { resolution, creator, sort }

/// Recto · Verso, définition minimale, créateur, « Sans art modifié », tri,
/// « Tout retirer » et le compte.
class MpcControls extends StatefulWidget {
  const MpcControls({
    super.key,
    required this.section,
    required this.images,
    required this.shown,
    required this.twoFaces,
    required this.actions,
    this.showsCount = true,
  });

  final MpcSection section;
  final List<MpcImage> images;
  final int shown;
  final bool twoFaces;
  final MpcActions actions;

  /// Au bout de la ligne ; sur téléphone, le compte a la sienne.
  final bool showsCount;

  @override
  State<MpcControls> createState() => _MpcControlsState();
}

class _MpcControlsState extends State<MpcControls> {
  _Menu? _open;
  final _portals = {
    for (final m in _Menu.values)
      m: OverlayPortalController(debugLabel: 'mpc-${m.name}'),
  };

  void _toggle(_Menu menu) {
    final next = _open == menu ? null : menu;
    for (final MapEntry(:key, :value) in _portals.entries) {
      if (key == next) {
        value.show();
      } else if (value.isShowing) {
        value.hide();
      }
    }
    setState(() => _open = next);
  }

  void _close() {
    if (_open == null) return;
    for (final p in _portals.values) {
      if (p.isShowing) p.hide();
    }
    setState(() => _open = null);
  }

  void _set(MpcFilters filters) {
    _close();
    widget.actions.onFilters(filters);
  }

  @override
  void didUpdateWidget(MpcControls old) {
    super.didUpdateWidget(old);
    // Une autre carte ou l'autre face : la liste ouverte n'a plus lieu
    // d'être.
    if (!identical(old.images, widget.images) && _open != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _close();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final strings = AppStrings.of(context);
    final f = widget.section.filters;
    final images = widget.images;
    Widget menu(
      _Menu m, {
      required Key buttonKey,
      Key? clearKey,
      required String label,
      String? active,
      VoidCallback? onClear,
      String hint = '',
      required List<FilterOption> options,
      required String? selected,
      required ValueChanged<String> onPick,
    }) => FilterDropdown(
      portal: _portals[m]!,
      buttonKey: buttonKey,
      clearKey: clearKey,
      label: label,
      active: active,
      open: _open == m,
      onToggle: () => _toggle(m),
      onClose: _close,
      onClear: onClear,
      searchHint: hint,
      options: options,
      selected: selected,
      onPick: onPick,
    );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 8,
        children: [
          if (widget.twoFaces)
            ForgeSegmented<FaceSide>(
              key: ForgeKeys.mpcFace,
              height: 28,
              values: FaceSide.values,
              selected: widget.section.face,
              label: (side) => side == FaceSide.front
                  ? strings.zoomFrontLabel
                  : strings.zoomBackLabel,
              onChanged: widget.actions.onFace,
            ),
          if (images.isNotEmpty) ...[
            menu(
              _Menu.resolution,
              buttonKey: ForgeKeys.mpcResolution,
              clearKey: ForgeKeys.mpcResolutionClear,
              label: strings.mpcResolutionLabel,
              active: switch (f.minimumDpi) {
                final dpi? => strings.mpcResolutionActive(dpi),
                null => null,
              },
              onClear: () => _set(f.withMinimumDpi(null)),
              options: [
                for (final dpi in MpcFilters.dpiChoices)
                  (value: '$dpi', label: strings.mpcResolutionOption(dpi)),
              ],
              selected: f.minimumDpi?.toString(),
              onPick: (v) => _set(f.withMinimumDpi(int.parse(v))),
            ),
            menu(
              _Menu.creator,
              buttonKey: ForgeKeys.mpcCreator,
              clearKey: ForgeKeys.mpcCreatorClear,
              label: strings.mpcCreatorLabel,
              active: f.creator,
              onClear: () => _set(f.withCreator(null)),
              hint: strings.mpcCreatorSearch,
              options: [
                for (final (name, count) in MpcFilters.creatorsOf(images))
                  (value: name, label: '$name · ${strings.mpcNumber(count)}'),
              ],
              selected: f.creator,
              onPick: (v) => _set(f.withCreator(v)),
            ),
            // Une étiquette absente ne prouve rien : sans aucune étiquette,
            // la case ne dirait rien (Q3). Cochée, elle reste décochable.
            if (f.withoutCustomArt || images.any((i) => i.isCustomArt))
              _Tip(
                message: strings.mpcNoAlteredTip,
                child: FilterCheckbox(
                  boxKey: ForgeKeys.mpcNoAltered,
                  label: strings.mpcNoAlteredLabel,
                  checked: f.withoutCustomArt,
                  onTap: () => _set(f.withCustomArtHidden(!f.withoutCustomArt)),
                ),
              ),
            menu(
              _Menu.sort,
              buttonKey: ForgeKeys.mpcSort,
              label: strings.mpcSortLabel(f.sort),
              options: [
                for (final s in MpcSort.values)
                  (value: s.name, label: strings.mpcSortOption(s)),
              ],
              selected: f.sort.name,
              onPick: (v) => _set(f.withSort(MpcSort.values.byName(v))),
            ),
            if (f.isActive)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: FilterLink(
                  key: ForgeKeys.mpcClearAll,
                  label: strings.filterClearAllLabel,
                  onTap: () => _set(f.cleared),
                ),
              ),
            if (widget.showsCount)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Text(
                  strings.mpcCount(
                    widget.shown,
                    images.length,
                    filtered: f.isActive,
                  ),
                  maxLines: 1,
                  style: ForgeText.ui(ForgeSize.body, color: c.fg2),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// L'infobulle de la section.
class _Tip extends StatelessWidget {
  const _Tip({required this.message, required this.child});

  final String message;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Tooltip(
      message: message,
      decoration: BoxDecoration(color: c.tip),
      textStyle: ForgeText.ui(ForgeSize.caption, color: c.tipFg),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      child: child,
    );
  }
}

/// Un bouton du message : celui du desktop ou celui du téléphone.
typedef MpcMessageButton = Widget Function({
  Key? key,
  IconData? icon,
  required String label,
  required VoidCallback onPressed,
});

/// Panne, refus, rien pour la carte, rien avec ces filtres.
class MpcMessage extends StatelessWidget {
  const MpcMessage({
    super.key,
    required this.title,
    required this.body,
    this.action,
    this.warn = false,
  });

  /// Ce que la section de [preview] a à dire ; `null` : elle a des images,
  /// ou les cherche.
  static MpcMessage? of(
    BuildContext context, {
    required PreviewState preview,
    required MpcActions actions,
    required MpcMessageButton button,
  }) {
    final strings = AppStrings.of(context);
    final section = preview.mpc!;
    final card = preview.openCard!;
    switch (section.load) {
      case MpcLoad.idle || MpcLoad.loading:
        return null;
      case MpcLoad.refused:
        return MpcMessage(
          warn: true,
          title: strings.mpcUnavailableTitle,
          body: strings.mpcRefusedBody,
        );
      case MpcLoad.failed:
        return MpcMessage(
          warn: true,
          title: strings.mpcUnavailableTitle,
          body: strings.mpcUnavailableBody,
          action: button(
            key: ForgeKeys.mpcRetry,
            icon: ForgeIcons.refresh,
            label: strings.mpcRetry,
            onPressed: actions.onRetry,
          ),
        );
      case MpcLoad.ready:
        if (preview.mpcImages.isEmpty) {
          return MpcMessage(
            title: strings.mpcEmptyTitle,
            // Deux faces : celle qui est montrée.
            body: strings.mpcEmptyBody(
              card.mpcNames.length > 1
                  ? card.mpcNames[section.face == FaceSide.back ? 1 : 0]
                  : card.name,
            ),
          );
        }
        if (preview.mpcShown.isEmpty) {
          return MpcMessage(
            title: strings.mpcFilteredTitle,
            body: strings.mpcFilteredBody(card.name),
            action: button(
              label: strings.mpcFilteredAction,
              onPressed: () => actions.onFilters(section.filters.cleared),
            ),
          );
        }
        return null;
    }
  }

  final String title;
  final String body;
  final Widget? action;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return SizedBox(
      width: 420,
      child: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Row(
              spacing: 8,
              children: [
                if (warn) Icon(ForgeIcons.alert, size: 16, color: c.wa),
                Flexible(
                  child: Text(
                    title,
                    style: ForgeText.ui(
                      ForgeSize.body,
                      color: c.fg1,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            Text(body, style: ForgeText.ui(ForgeSize.body, color: c.fg2)),
            ?action,
          ],
        ),
      ),
    );
  }
}

/// Une image du catalogue : créateur, définition, « Art modifié » ou
/// « Sélectionnée » ; nom libre en infobulle. Une image qui manque ne
/// s'applique pas.
class MpcTile extends StatefulWidget {
  const MpcTile({
    super.key,
    required this.image,
    required this.thumbnailImage,
    required this.selected,
    required this.onTap,
    required this.onApplyAll,
    required this.onZoom,
    required this.onRetry,
    required this.canRetry,
    this.applyAllLabel,
    this.touch = false,
  });

  final MpcImage image;
  final ThumbnailImage thumbnailImage;
  final bool selected;
  final VoidCallback onTap;

  /// Au doigt, rien ne se survole : la loupe est toujours là.
  final bool touch;

  /// « Aux 4 » au survol ; `null` : rien.
  final String? applyAllLabel;
  final VoidCallback onApplyAll;
  final VoidCallback onZoom;
  final VoidCallback onRetry;
  final bool Function() canRetry;

  @override
  State<MpcTile> createState() => _MpcTileState();
}

class _MpcTileState extends State<MpcTile> {
  bool _hover = false;
  bool _pressed = false;
  bool _failed = false;

  /// « Réessayer » recrée l'image.
  int _attempt = 0;

  ImageProvider get _provider =>
      widget.thumbnailImage(widget.image.art.thumbnailUrl);

  @override
  void didUpdateWidget(MpcTile old) {
    super.didUpdateWidget(old);
    if (old.image.id != widget.image.id) _failed = false;
  }

  void _press(PointerEvent e, bool down) {
    if (e.kind != PointerDeviceKind.touch || _pressed == down) return;
    setState(() => _pressed = down);
  }

  Future<void> _retry() async {
    widget.onRetry();
    await _provider.evict();
    if (!mounted) return;
    setState(() {
      _failed = false;
      _attempt++;
    });
  }

  Widget _onError(BuildContext context, Object _, StackTrace? _) {
    if (!_failed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_failed) setState(() => _failed = true);
      });
    }
    return _missing();
  }

  Widget _missing() => _MissingImage(
    onRetry: widget.canRetry() ? _retry : null,
    touch: widget.touch,
  );

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final strings = AppStrings.of(context);
    final size = BandTileSize.of(context);
    final image = widget.image;
    final card = CardKey('mpc-${image.id}');
    final applyAll = widget.applyAllLabel;
    return MouseRegion(
      cursor: _failed ? SystemMouseCursors.basic : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Listener(
        onPointerDown: (e) => _press(e, true),
        onPointerUp: (e) => _press(e, false),
        onPointerCancel: (e) => _press(e, false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _failed ? null : widget.onTap,
          child: SizedBox(
            width: size.width,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                TileHover(
                  hover: _hover && !_failed,
                  pressed: _pressed && !_failed,
                  radius: BorderRadius.circular(ForgeRadius.card),
                  liftKey: ForgeKeys.tileLift(card),
                  shadowKey: ForgeKeys.tileShadow(card),
                  pressKey: ForgeKeys.tilePress(card),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      if (widget.selected)
                        Positioned(
                          left: -4,
                          top: -4,
                          right: -4,
                          bottom: -4,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              border: Border.all(color: c.fg1, width: 2),
                              borderRadius: BorderRadius.circular(
                                ForgeRadius.card,
                              ),
                            ),
                          ),
                        ),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(ForgeRadius.card),
                        child: SizedBox(
                          width: size.width,
                          height: size.height,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ColoredBox(color: c.sf2),
                              if (_failed)
                                _missing()
                              else
                                Image(
                                  key: ValueKey(_attempt),
                                  image: _provider,
                                  fit: BoxFit.cover,
                                  frameBuilder:
                                      (context, child, frame, wasSync) =>
                                          frame == null && !wasSync
                                          ? const SkeletonBox(
                                              radius: ForgeRadius.none,
                                            )
                                          : child,
                                  errorBuilder: _onError,
                                ),
                              if (applyAll != null && _hover && !_failed)
                                Positioned(
                                  left: 6,
                                  bottom: 6,
                                  child: FadeInOnMount(
                                    duration: ForgeMotion.pick(
                                      ForgeMotion.hover,
                                      reduced: ForgeMotion.reducedOf(context),
                                    ),
                                    child: ApplyAllButton(
                                      key: ForgeKeys.applyAllOn(card),
                                      label: applyAll,
                                      onPressed: widget.onApplyAll,
                                    ),
                                  ),
                                ),
                              if ((_hover || widget.touch) && !_failed)
                                Positioned(
                                  right: widget.touch ? 0 : 3,
                                  bottom: widget.touch ? 0 : 3,
                                  child: ZoomButton(
                                    touch: widget.touch,
                                    key: ForgeKeys.mpcZoom(image.id),
                                    onPressed: widget.onZoom,
                                    semanticLabel: strings.mpcZoomSemanticLabel,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Le nom libre, sous l'image : il ne couvre pas « Aux N ».
                _Tip(
                  message: image.name,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                        SizedBox(
                          width: size.width,
                          child: Text(
                            image.creator,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ForgeText.ui(
                              ForgeSize.caption,
                              color: c.fg1,
                            ),
                          ),
                        ),
                        Text(
                          strings.mpcDpi(image.dpi),
                          maxLines: 1,
                          style: ForgeText.mono(
                            ForgeSize.caption,
                            color: c.fg3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (widget.selected)
                  const SelectedLabel()
                else if (image.isCustomArt)
                  ForgeChip(strings.mpcAlteredChip),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// « Image non téléchargée » et « Réessayer », à la place de l'image.
class _MissingImage extends StatelessWidget {
  const _MissingImage({required this.onRetry, required this.touch});

  final bool touch;

  /// `null` : Google refuse, rien à réessayer.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final strings = AppStrings.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 8,
        children: [
          Icon(ForgeIcons.alert, size: 16, color: c.wa),
          Text(
            strings.mpcImageMissing,
            textAlign: TextAlign.center,
            style: ForgeText.ui(ForgeSize.caption, color: c.fg1),
          ),
          if (onRetry case final retry?)
            Semantics(
              button: true,
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: retry,
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: touch ? 12 : 0),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 4,
                      children: [
                        Icon(ForgeIcons.refresh, size: 12, color: c.fg1),
                        Flexible(
                          child: Text(
                            strings.mpcRetry,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                ForgeText.ui(
                                  ForgeSize.caption,
                                  color: c.fg1,
                                  weight: FontWeight.w700,
                                ).copyWith(
                                  decoration: TextDecoration.underline,
                                  decorationColor: c.fg1,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// « + Afficher plus », en tirets, et « 30 sur 1 426 » dessous.
class MpcMoreTile extends StatefulWidget {
  const MpcMoreTile({super.key, required this.count, required this.onTap});

  final String count;
  final VoidCallback onTap;

  @override
  State<MpcMoreTile> createState() => _MpcMoreTileState();
}

class _MpcMoreTileState extends State<MpcMoreTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final size = BandTileSize.of(context);
    return SizedBox(
      width: size.width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Semantics(
            button: true,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              onEnter: (_) => setState(() => _hover = true),
              onExit: (_) => setState(() => _hover = false),
              child: GestureDetector(
                key: ForgeKeys.mpcMore,
                behavior: HitTestBehavior.opaque,
                onTap: widget.onTap,
                child: CustomPaint(
                  foregroundPainter: DashedBorder(
                    color: _hover ? c.fg1 : c.fg3,
                  ),
                  child: SizedBox(
                    width: size.width,
                    height: size.height,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 8,
                      children: [
                        Icon(ForgeIcons.plus, size: 20, color: c.fg1),
                        Text(
                          AppStrings.of(context).mpcMoreLabel,
                          textAlign: TextAlign.center,
                          style: ForgeText.ui(
                            ForgeSize.body,
                            color: c.fg1,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Text(
            widget.count,
            maxLines: 1,
            style: ForgeText.ui(ForgeSize.caption, color: c.fg2),
          ),
        ],
      ),
    );
  }
}
