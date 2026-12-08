import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/models/card_details.dart';
import '../../domain/models/card_face.dart';
import '../../domain/models/card_language.dart';
import '../../domain/models/printing.dart';
import '../../domain/printing_strip.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'card_tile.dart';
import 'forge_buttons.dart';
import 'forge_segmented.dart';
import 'key_cap.dart';

/// Vue grande carte (FT-084, maquette refs/agrandir, planches 2·B → 2·F2) :
/// fond `scrim` sous la barre, boîte 760 × 571 centrée entre deux flèches,
/// carte 380 × 531 à gauche, infos et actions à droite. Réduite d'un seul
/// facteur sous 936 × 657 (barre comprise).
class CardZoomView extends StatelessWidget {
  const CardZoomView({
    super.key,
    required this.preview,
    required this.thumbnailImage,
    required this.onClose,
    required this.onStep,
    required this.onFace,
    required this.onChange,
    required this.onUse,
  });

  final PreviewState preview;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onClose;
  final ValueChanged<int> onStep;
  final ValueChanged<FaceSide> onFace;
  final VoidCallback onChange;
  final VoidCallback onUse;

  static const double boxWidth = 760;
  static const double boxHeight = 571;
  static const double arrowSize = 40;
  static const double arrowGap = 24;
  static const double groupWidth = boxWidth + 2 * (arrowGap + arrowSize);

  @override
  Widget build(BuildContext context) {
    final data = _ZoomData.of(preview);
    if (data == null) return const SizedBox.shrink();
    final c = ForgeColors.of(context);
    final printings = data.mode == ZoomMode.printings;
    final primary = printings
        ? (data.current ? null : onUse)
        : (data.canChange ? onChange : null);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => onStep(-1),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => onStep(1),
        if (data.hasBack) ...{
          const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
              onFace(FaceSide.front),
          const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
              onFace(FaceSide.back),
        },
      },
      child: _ZoomFocus(
        onEnter: primary,
        child: Stack(
          key: ForgeKeys.zoomView,
          children: [
            Positioned.fill(
              child: GestureDetector(
                key: ForgeKeys.zoomScrim,
                onTap: onClose,
                child: ColoredBox(color: c.scrim),
              ),
            ),
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: groupWidth,
                      height: boxHeight,
                      child: Row(
                        children: [
                          _Arrow(
                            key: ForgeKeys.zoomPrev,
                            icon: ForgeIcons.chevLeft,
                            label: zoomPrevLabel(printings: printings),
                            onTap: data.index > 0 ? () => onStep(-1) : null,
                          ),
                          const SizedBox(width: arrowGap),
                          _Box(
                            data: data,
                            thumbnailImage: thumbnailImage,
                            onClose: onClose,
                            onFace: onFace,
                            onChange: onChange,
                            onUse: onUse,
                          ),
                          const SizedBox(width: arrowGap),
                          _Arrow(
                            key: ForgeKeys.zoomNext,
                            icon: ForgeIcons.chevRight,
                            label: zoomNextLabel(printings: printings),
                            onTap: data.index < data.count - 1
                                ? () => onStep(1)
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            _Precache(urls: data.neighbours, thumbnailImage: thumbnailImage),
          ],
        ),
      ),
    );
  }
}

/// Prend le focus à l'ouverture et le garde dans la vue (Tab y tourne).
/// `autofocus` ne suffit pas : la page a déjà un nœud focalisé.
/// Entrée = [onEnter] (action principale) tant qu'aucun bouton de la vue
/// n'a le focus ; sur un bouton focalisé, Entrée active ce bouton.
class _ZoomFocus extends StatefulWidget {
  const _ZoomFocus({required this.onEnter, required this.child});

  final VoidCallback? onEnter;
  final Widget child;

  @override
  State<_ZoomFocus> createState() => _ZoomFocusState();
}

class _ZoomFocusState extends State<_ZoomFocus> {
  final FocusScopeNode _node = FocusScopeNode(debugLabel: 'zoom');

  /// Nœud focalisé à l'ouverture, sinon le nœud de la page qui entoure la
  /// vue : il retrouve le focus à la fermeture. Sinon le focus retombe sur
  /// la portée de la route, au-dessus des raccourcis de la page, et Échap ne
  /// fait plus rien.
  FocusNode? _previous;
  FocusNode? _page;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Premier nœud focalisable au-dessus de la vue (le `Focus` de la page).
    final near = Focus.maybeOf(context);
    _page = near == null
        ? null
        : [
            near,
            ...near.ancestors,
          ].where((n) => n is! FocusScopeNode && n.canRequestFocus).firstOrNull;
  }

  @override
  void initState() {
    super.initState();
    final now = FocusManager.instance.primaryFocus;
    _previous = now is FocusScopeNode ? null : now;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _node.requestFocus();
    });
  }

  @override
  void dispose() {
    final targets = [?_previous, ?_page];
    _node.dispose();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final node in targets) {
        if (node.context != null && node.canRequestFocus) {
          node.requestFocus();
          return;
        }
      }
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Shortcuts(
    shortcuts: const {
      SingleActivator(LogicalKeyboardKey.enter): _PrimaryIntent(),
    },
    child: Actions(
      actions: {
        _PrimaryIntent: _PrimaryAction(
          () =>
              widget.onEnter != null &&
              FocusManager.instance.primaryFocus == _node,
          () => widget.onEnter?.call(),
        ),
      },
      child: FocusScope(node: _node, child: widget.child),
    ),
  );
}

class _PrimaryIntent extends Intent {
  const _PrimaryIntent();
}

/// Désactivée quand un bouton a le focus : Entrée retombe alors sur
/// l'activation ordinaire de ce bouton.
class _PrimaryAction extends Action<_PrimaryIntent> {
  _PrimaryAction(this.enabled, this.run);

  final bool Function() enabled;
  final VoidCallback run;

  @override
  bool isEnabled(_PrimaryIntent intent) => enabled();

  @override
  Object? invoke(_PrimaryIntent intent) {
    run();
    return null;
  }
}

/// Ce que montre la vue, en mode cartes ou impressions.
class _ZoomData {
  const _ZoomData({
    required this.mode,
    required this.card,
    required this.face,
    required this.index,
    required this.count,
    required this.title,
    required this.otherFace,
    required this.code,
    required this.language,
    required this.frame,
    required this.hasBack,
    required this.image,
    required this.thumbnail,
    required this.printing,
    required this.artist,
    required this.lowRes,
    required this.current,
    required this.canChange,
    required this.neighbours,
  });

  final ZoomMode mode;
  final PreviewCard card;
  final FaceSide face;
  final int index;
  final int count;
  final String title;
  final String? otherFace;
  final String code;
  final CardLanguage language;
  final String? frame;
  final bool hasBack;
  final CardFace? image;
  final Uri? thumbnail;

  /// Valeur de la ligne « Impression ».
  final String printing;
  final String? artist;
  final bool lowRes;

  /// Mode impressions : l'impression montrée est la sélectionnée.
  final bool current;
  final bool canChange;

  /// Images grandes des voisines, préchargées.
  final List<Uri> neighbours;

  bool get design => card.design != null && mode == ZoomMode.cards;

  static _ZoomData? of(PreviewState p) {
    final z = p.zoom;
    final card = p.zoomCard;
    if (z == null || card == null) return null;
    return switch (z.mode) {
      ZoomMode.cards => _cards(p, z, card),
      ZoomMode.printings => _printings(p, z, card),
    };
  }

  static String _printingValue(CardDetails d, String set) {
    final name = d.setName ?? set.toUpperCase();
    return d.releaseYear == null ? name : '$name ${d.releaseYear}';
  }

  static ({String title, String? other}) _titles(
    CardDetails d,
    FaceSide face,
    bool hasBack,
    String fallback,
  ) {
    final title = d.titleOf(face, fallback: fallback);
    if (!hasBack || d.faceNames.length < 2) return (title: title, other: null);
    final back = face == FaceSide.back;
    return (
      title: title,
      other: zoomOtherFace(
        backShown: back,
        name: d.titleOf(back ? FaceSide.front : FaceSide.back, fallback: ''),
      ),
    );
  }

  static _ZoomData _cards(PreviewState p, ZoomSession z, PreviewCard card) {
    final stops = p.zoomStops;
    final index = stops.indexOf(z.card);
    final hasBack =
        card.dfc &&
        card.backThumbnailUrl != null &&
        card.largeOf(FaceSide.back) != null;
    final face = hasBack ? z.face : FaceSide.front;
    final d = card.details;
    final t = _titles(d, face, hasBack, card.name);
    final design = card.design;
    final image = card.largeOf(face);
    return _ZoomData(
      mode: ZoomMode.cards,
      card: card,
      face: face,
      index: index,
      count: stops.length,
      title: t.title,
      otherFace: t.other,
      code: card.code,
      language: card.lang,
      frame: frameLabelOf(
        frameEffects: d.frameEffects,
        borderColor: d.borderColor,
        promo: d.promo,
      ),
      hasBack: hasBack,
      image: image,
      thumbnail: face == FaceSide.back
          ? card.backThumbnailUrl
          : card.thumbnailUrl,
      printing: design != null
          ? zoomPersoPrinting(design.name)
          : _printingValue(d, card.set),
      artist: design != null ? null : d.artistOf(face),
      lowRes: card.lowRes && design == null && image?.source == null,
      current: true,
      canChange: card.oracleId != null,
      neighbours: [
        for (final i in [index - 1, index + 1])
          if (i >= 0 && i < stops.length)
            if (p.cardFor(stops[i])?.largeOf(FaceSide.front) case final f?)
              f.imageUrl,
      ],
    );
  }

  static List<CardFace> _printFaces(PreviewState p, Printing printing) {
    final scan =
        p.scans[PreviewState.sharpKey(
          printing.set,
          printing.number,
          printing.lang,
        )];
    if (scan == null) return printing.faces;
    return [
      CardFace(
        side: FaceSide.front,
        imageUrl: scan.front,
        source: CardFace.gatherer,
      ),
      if (scan.back case final back?)
        CardFace(
          side: FaceSide.back,
          imageUrl: back,
          source: CardFace.gatherer,
        ),
    ];
  }

  static _ZoomData? _printings(
    PreviewState p,
    ZoomSession z,
    PreviewCard card,
  ) {
    final stops = p.zoomPrintings;
    final index = stops.indexWhere((v) => v.key == z.variant);
    if (index < 0) return null;
    final v = stops[index];
    final language = p.openLanguage;
    Printing shown(ArtworkVariant v) => v.shown(
      PrintingStrip.shownLanguage(
        current: v.key == card.variantKey,
        cardLanguage: card.lang.code,
        inLanguage: p.inLanguage(v),
        language: language,
      ),
    );
    final printing = shown(v);
    final faces = _printFaces(p, printing);
    CardFace? faceOf(FaceSide side) {
      for (final f in faces) {
        if (f.side == side) return f;
      }
      return null;
    }

    final hasBack =
        printing.backThumbnailUrl != null && faceOf(FaceSide.back) != null;
    final face = hasBack ? z.face : FaceSide.front;
    final d = printing.details;
    final t = _titles(d, face, hasBack, card.name);
    final image = faceOf(face);
    return _ZoomData(
      mode: ZoomMode.printings,
      card: card,
      face: face,
      index: index,
      count: stops.length,
      title: t.title,
      otherFace: t.other,
      code: cardCode(printing.set, printing.number),
      language: CardLanguage.fromCode(printing.lang) ?? CardLanguage.en,
      frame: frameLabel(printing),
      hasBack: hasBack,
      image: image,
      thumbnail: face == FaceSide.back
          ? printing.backThumbnailUrl
          : printing.thumbnailUrl,
      printing: _printingValue(d, printing.set),
      artist: d.artistOf(face) ?? printing.artist,
      lowRes: printing.lowRes && image?.source == null,
      current: v.isCurrent,
      canChange: false,
      neighbours: [
        for (final i in [index - 1, index + 1])
          if (i >= 0 && i < stops.length)
            if (shown(stops[i]).faces.firstOrNull case final f?) f.imageUrl,
      ],
    );
  }
}

class _Box extends StatefulWidget {
  const _Box({
    required this.data,
    required this.thumbnailImage,
    required this.onClose,
    required this.onFace,
    required this.onChange,
    required this.onUse,
  });

  final _ZoomData data;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onClose;
  final ValueChanged<FaceSide> onFace;
  final VoidCallback onChange;
  final VoidCallback onUse;

  @override
  State<_Box> createState() => _BoxState();
}

class _BoxState extends State<_Box> {
  /// Dimensions lues sur l'image décodée (Gatherer, Scryfall sans format
  /// connu).
  Size? _decoded;
  Uri? _decodedFor;

  String _imageRow() {
    final d = widget.data;
    final image = d.image;
    final decoded = _decodedFor == image?.imageUrl ? _decoded : null;
    String? size(Size? s) =>
        s == null ? null : '${s.width.round()} × ${s.height.round()}';
    if (d.design && image?.source == CardFace.design) {
      final design = d.card.design!;
      return zoomImageLabel(
        'Design perso',
        d.face == FaceSide.front ? design.size.toString() : size(decoded),
      );
    }
    if (image?.source == CardFace.gatherer) {
      return zoomImageLabel('Gatherer', size(decoded));
    }
    if (d.lowRes) return zoomLowResImage;
    final path = image?.imageUrl.path ?? '';
    if (path.contains('/png/')) {
      return zoomImageLabel('Scryfall png', '745 × 1040');
    }
    if (path.contains('/large/')) {
      return zoomImageLabel('Scryfall large', '672 × 936');
    }
    return zoomImageLabel('Scryfall', size(decoded));
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final d = widget.data;
    final printings = d.mode == ZoomMode.printings;
    final rows = <(String, String)>[
      (zoomPrintingRow, d.printing),
      if (!d.design) (zoomLanguageRow, d.language.label),
      if (d.artist case final a?) (zoomArtistRow, a),
      (zoomCopiesRow, '×${d.card.qty}'),
      (zoomImageRow, _imageRow()),
    ];
    return Container(
      width: CardZoomView.boxWidth,
      height: CardZoomView.boxHeight,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.sf,
        border: Border.all(color: c.hl),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x59191E25),
            blurRadius: 60,
            offset: Offset(0, 24),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: 420,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.sf2,
              border: Border(right: BorderSide(color: c.hl)),
            ),
            child: _CardImage(
              key: ForgeKeys.zoomImage,
              image: d.image?.imageUrl,
              thumbnail: d.thumbnail,
              thumbnailImage: widget.thumbnailImage,
              lowRes: d.lowRes ? d.language : null,
              onDecoded: (url, size) => setState(() {
                _decodedFor = url;
                _decoded = size;
              }),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    spacing: 8,
                    children: [
                      Flexible(
                        child: Text(
                          printings
                              ? zoomPrintingCounter(d.index + 1, d.count)
                              : zoomCardCounter(d.index + 1, d.count),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ForgeText.mono(12, color: c.fg3),
                        ),
                      ),
                      if (printings)
                        Flexible(child: _StatusPill(current: d.current)),
                      const Spacer(),
                      IconButton(
                        key: ForgeKeys.zoomClose,
                        tooltip: zoomCloseLabel,
                        onPressed: widget.onClose,
                        iconSize: 16,
                        visualDensity: VisualDensity.compact,
                        icon: Icon(ForgeIcons.x, color: c.fg3),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    d.title,
                    style: ForgeText.ui(
                      18,
                      color: c.fg1,
                      weight: FontWeight.w600,
                    ).copyWith(letterSpacing: -.18, height: 1.3),
                  ),
                  if (d.otherFace case final other?)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(other, style: ForgeText.ui(13, color: c.fg3)),
                    ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(d.code, style: ForgeText.mono(12, color: c.fg3)),
                      Text(
                        d.language.tag,
                        style: ForgeText.mono(
                          12,
                          color: c.fg2,
                          weight: FontWeight.w500,
                        ),
                      ),
                      if (d.frame case final frame?)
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
                            frame,
                            style: ForgeText.ui(
                              11,
                              color: c.prt,
                              weight: FontWeight.w500,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (d.hasBack)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Row(
                        spacing: 6,
                        children: [
                          ForgeSegmented<FaceSide>(
                            values: FaceSide.values,
                            selected: d.face,
                            label: (f) => f == FaceSide.front
                                ? zoomFrontLabel
                                : zoomBackLabel,
                            onChanged: widget.onFace,
                          ),
                          const SizedBox(width: 4),
                          const KeyCap('↑'),
                          const KeyCap('↓'),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),
                  for (final (label, value) in rows)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 96,
                            child: Text(
                              label,
                              style: ForgeText.ui(13, color: c.fg3),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              value,
                              style: ForgeText.ui(13, color: c.fg1),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (d.lowRes)
                    _Note(text: lowResTooltip(d.language), warn: true)
                  else if (d.card.fallback && !printings)
                    const _Note(text: fallbackReason),
                  const Spacer(),
                  if (printings) ...[
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (!d.current)
                          ForgePrimaryButton(
                            key: ForgeKeys.zoomUse,
                            label: zoomUseLabel,
                            onPressed: widget.onUse,
                          ),
                        ForgeSecondaryButton(
                          key: ForgeKeys.zoomReturn,
                          label: zoomReturnLabel,
                          height: 36,
                          onPressed: widget.onClose,
                        ),
                      ],
                    ),
                  ] else if (d.canChange)
                    ForgeSecondaryButton(
                      key: ForgeKeys.zoomChange,
                      label: zoomChangeLabel,
                      icon: ForgeIcons.layers,
                      height: 36,
                      onPressed: widget.onChange,
                    ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 16,
                    runSpacing: 6,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 6,
                        children: [
                          const KeyCap('←'),
                          const KeyCap('→'),
                          Text(
                            printings
                                ? zoomNeighbourPrinting
                                : zoomNeighbourCard,
                            style: ForgeText.ui(12, color: c.fg3),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 6,
                        children: [
                          const KeyCap(zoomEscapeKey),
                          Text(
                            zoomCloseShort,
                            style: ForgeText.ui(12, color: c.fg3),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.current});

  final bool current;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: current ? c.prbg : c.hl,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        current ? zoomSelectedLabel : zoomNotAppliedLabel,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: ForgeText.ui(
          11,
          color: current ? c.prt : c.fg2,
          weight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text, this.warn = false});

  final String text;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Icon(
            warn ? ForgeIcons.alert : ForgeIcons.info,
            size: 14,
            color: warn ? c.wa : c.fg3,
          ),
          Expanded(
            child: Text(text, style: ForgeText.ui(12, color: c.fg2)),
          ),
        ],
      ),
    );
  }
}

/// Flèche ‹ › de 40 px (maquette H) : repos `sf` / `hl` / `fg1`, survol
/// `pr` avec icône blanche, désactivée `fg4` à 45 %, ombre
/// `0 4 12 rgba(25,30,37,.18)`.
class _Arrow extends StatefulWidget {
  const _Arrow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  State<_Arrow> createState() => _ArrowState();
}

class _ArrowState extends State<_Arrow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final enabled = widget.onTap != null;
    final hot = enabled && _hover;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: Opacity(
            opacity: enabled ? 1 : .45,
            child: Container(
              width: CardZoomView.arrowSize,
              height: CardZoomView.arrowSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: hot ? c.pr : c.sf,
                shape: BoxShape.circle,
                border: Border.all(color: hot ? c.pr : c.hl),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x2E191E25),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(
                widget.icon,
                size: 20,
                color: !enabled
                    ? c.fg4
                    : hot
                    ? Colors.white
                    : c.fg1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Carte 380 × 531, radius 18 : l'image grande, ou en attendant la vignette
/// agrandie floutée avec la pastille de chargement ; en cas d'échec, la
/// vignette nette.
class _CardImage extends StatefulWidget {
  const _CardImage({
    super.key,
    required this.image,
    required this.thumbnail,
    required this.thumbnailImage,
    required this.lowRes,
    required this.onDecoded,
  });

  final Uri? image;
  final Uri? thumbnail;
  final ThumbnailImage thumbnailImage;

  /// Langue de l'image basse définition, sinon `null`.
  final CardLanguage? lowRes;
  final void Function(Uri url, Size size) onDecoded;

  @override
  State<_CardImage> createState() => _CardImageState();
}

enum _Load { loading, loaded, failed }

class _CardImageState extends State<_CardImage> {
  ImageStream? _stream;
  ImageStreamListener? _listener;
  ImageInfo? _info;
  _Load _load = _Load.loading;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(_CardImage old) {
    super.didUpdateWidget(old);
    if (old.image != widget.image) _resolve();
  }

  void _resolve() {
    final url = widget.image;
    _stop();
    if (url == null) {
      _load = _Load.failed;
      return;
    }
    _load = _Load.loading;
    final stream = widget
        .thumbnailImage(url)
        .resolve(createLocalImageConfiguration(context));
    final listener = ImageStreamListener(
      (info, synchronousCall) {
        if (!mounted) {
          info.dispose();
          return;
        }
        final size = Size(
          info.image.width.toDouble(),
          info.image.height.toDouble(),
        );
        void apply() {
          _info?.dispose();
          _info = info;
          _load = _Load.loaded;
        }

        if (synchronousCall) {
          // Image déjà en cache (voisine préchargée) : montrée dès cette
          // frame, sans passer par « Chargement… ». Le parent est prévenu
          // après la frame (on est dans son build).
          apply();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) widget.onDecoded(url, size);
          });
        } else {
          setState(apply);
          widget.onDecoded(url, size);
        }
      },
      onError: (_, _) {
        if (!mounted) return;
        setState(() => _load = _Load.failed);
      },
    );
    // Abonnement synchrone : une image ou une erreur déjà connue arrive
    // tout de suite. L'auditeur ne doit rien lever (le parent est prévenu
    // après la frame) : une exception ici serait signalée à **tous** les
    // auditeurs du flux, dont les `Image` qui partagent l'image.
    _stream = stream;
    _listener = listener;
    stream.addListener(listener);
  }

  void _stop() {
    final listener = _listener;
    if (listener != null) _stream?.removeListener(listener);
    _stream = null;
    _listener = null;
    _info?.dispose();
    _info = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final thumb = widget.thumbnail;
    Widget thumbnail() => thumb == null
        ? ColoredBox(color: c.hl)
        : Image(
            image: widget.thumbnailImage(thumb),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => ColoredBox(color: c.hl),
          );
    final info = _info;
    return Container(
      width: 380,
      height: 531,
      foregroundDecoration: BoxDecoration(
        border: Border.all(color: c.hl),
        borderRadius: BorderRadius.circular(18),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          fit: StackFit.expand,
          children: [
            switch (_load) {
              _Load.loaded when info != null => RawImage(
                image: info.image,
                fit: BoxFit.cover,
              ),
              _Load.failed => thumbnail(),
              _ => ImageFiltered(
                imageFilter: ui.ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                child: thumbnail(),
              ),
            },
            if (_load == _Load.loading) ...[
              const Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: LinearProgressIndicator(minHeight: 3),
              ),
              const Positioned(
                left: 0,
                right: 0,
                bottom: 18,
                child: Center(child: _Pill(text: zoomLoadingLabel, spin: true)),
              ),
            ],
            if (_load == _Load.failed && widget.image != null)
              const Positioned(
                left: 0,
                right: 0,
                bottom: 18,
                child: Center(child: _Pill(text: zoomFailedLabel)),
              ),
            if (widget.lowRes case final lang?)
              Positioned(
                right: 10,
                bottom: 10,
                child: LowResBadge(language: lang),
              ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, this.spin = false});

  final String text;
  final bool spin;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: c.tip,
        borderRadius: BorderRadius.circular(6),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40191E25),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          if (spin)
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 1.6,
                color: c.tipFg,
              ),
            ),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ForgeText.ui(12, color: c.tipFg),
            ),
          ),
        ],
      ),
    );
  }
}

/// Précharge les images grandes des voisines (← →).
class _Precache extends StatefulWidget {
  const _Precache({required this.urls, required this.thumbnailImage});

  final List<Uri> urls;
  final ThumbnailImage thumbnailImage;

  @override
  State<_Precache> createState() => _PrecacheState();
}

class _PrecacheState extends State<_Precache> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _run();
  }

  @override
  void didUpdateWidget(_Precache old) {
    super.didUpdateWidget(old);
    if (old.urls.join() != widget.urls.join()) _run();
  }

  void _run() {
    for (final url in widget.urls) {
      precacheImage(widget.thumbnailImage(url), context, onError: (_, _) {});
    }
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
