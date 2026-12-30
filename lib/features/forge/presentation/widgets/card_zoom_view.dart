import '../../../../l10n/app_strings.dart';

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
import '../theme/forge_radius.dart';
import '../theme/forge_shadow.dart';
import '../theme/forge_text.dart';
import 'card_tile.dart';
import 'forge_buttons.dart';
import 'forge_segmented.dart';
import 'key_cap.dart';

/// Vue grande carte (FT-084, recomposée en FT-098 sur la maquette A3) :
/// voile `scrim` sous la barre, au centre la flèche ←, la carte 400 × 559,
/// la colonne d'infos 250 et la flèche →, à 28 l'une de l'autre. Réduite
/// d'un seul facteur quand la fenêtre est plus petite.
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

  static const double imageWidth = 400;
  static const double imageHeight = 559;
  static const double columnWidth = 250;
  static const double arrowSize = 40;
  static const double gap = 28;
  static const double groupWidth =
      2 * arrowSize + imageWidth + columnWidth + 4 * gap;

  @override
  Widget build(BuildContext context) {
    final data = _ZoomData.of(preview, AppStrings.of(context));
    if (data == null) return const SizedBox.shrink();
    final c = ForgeColors.of(context);
    final words = _Words.of(data.mode, AppStrings.of(context));
    final primary = data.picks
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
                // FT-091 : le voile est le token `scrim`, plus de couleur
                // littérale dans la vue (liste B sans exception restante).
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
                      height: imageHeight,
                      child: Row(
                        children: [
                          _Arrow(
                            key: ForgeKeys.zoomPrev,
                            icon: ForgeIcons.chevLeft,
                            label: words.previous,
                            onTap: data.index > 0 ? () => onStep(-1) : null,
                          ),
                          const SizedBox(width: gap),
                          _Box(
                            data: data,
                            thumbnailImage: thumbnailImage,
                            onClose: onClose,
                            onFace: onFace,
                            onChange: onChange,
                            onUse: onUse,
                          ),
                          const SizedBox(width: gap),
                          _Arrow(
                            key: ForgeKeys.zoomNext,
                            icon: ForgeIcons.chevRight,
                            label: words.next,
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

/// Les mots de la vue, selon ce que ← → font défiler.
typedef _ZoomWords = ({
  String previous,
  String next,
  String Function(int i, int n) count,
  String step,
  String escape,

  /// « Utiliser … » et « Retour aux … » ; `null` : rien à choisir.
  ({String use, String back})? pick,
});

abstract final class _Words {
  static _ZoomWords of(ZoomMode mode, AppStrings s) => switch (mode) {
    ZoomMode.cards => (
      previous: s.zoomPrevLabel(printings: false),
      next: s.zoomNextLabel(printings: false),
      count: s.zoomCardCount,
      step: s.zoomStepCard,
      escape: s.zoomEscapeCard,
      pick: null,
    ),
    ZoomMode.printings => (
      previous: s.zoomPrevLabel(printings: true),
      next: s.zoomNextLabel(printings: true),
      count: s.zoomPrintingCount,
      step: s.zoomStepPrinting,
      escape: s.zoomEscapePrinting,
      pick: (use: s.zoomUseLabel, back: s.zoomReturnLabel),
    ),
    ZoomMode.mpc => (
      previous: s.mpcZoomPrevLabel,
      next: s.mpcZoomNextLabel,
      count: s.mpcZoomCount,
      step: s.mpcZoomStep,
      escape: s.zoomEscapePrinting,
      pick: (use: s.mpcZoomUseLabel, back: s.mpcZoomReturnLabel),
    ),
  };
}

/// Ce que montre la vue, en mode cartes, impressions ou MPC.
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
    required this.year,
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
    this.dpi,
  });

  final ZoomMode mode;
  final PreviewCard card;
  final FaceSide face;
  final int index;
  final int count;
  final String title;
  final String? otherFace;
  final String code;
  final int? year;
  final CardLanguage language;
  final String? frame;
  final bool hasBack;
  final CardFace? image;
  final Uri? thumbnail;

  /// Valeur de la ligne « Impression ».
  final String printing;
  final String? artist;
  final bool lowRes;

  /// Mode impressions ou MPC : l'art montré est le sélectionné.
  final bool current;
  final bool canChange;

  /// Images grandes des voisines, préchargées.
  final List<Uri> neighbours;

  /// Mode MPC : la définition de l'image, dite par le catalogue.
  final int? dpi;

  /// La vue sert à choisir un art de la carte ouverte.
  bool get picks => mode != ZoomMode.cards;

  bool get design => card.design != null && mode == ZoomMode.cards;

  static _ZoomData? of(PreviewState p, AppStrings strings) {
    final z = p.zoom;
    final card = p.zoomCard;
    if (z == null || card == null) return null;
    return switch (z.mode) {
      ZoomMode.cards => _cards(p, z, card, strings),
      ZoomMode.printings => _printings(p, z, card, strings),
      ZoomMode.mpc => _mpc(p, card, strings),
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
    AppStrings strings,
  ) {
    final title = d.titleOf(face, fallback: fallback);
    if (!hasBack || d.faceNames.length < 2) return (title: title, other: null);
    final back = face == FaceSide.back;
    return (
      title: title,
      other: strings.zoomOtherFace(
        backShown: back,
        name: d.titleOf(back ? FaceSide.front : FaceSide.back, fallback: ''),
      ),
    );
  }

  static _ZoomData _cards(
    PreviewState p,
    ZoomSession z,
    PreviewCard card,
    AppStrings strings,
  ) {
    final stops = p.zoomStops;
    final index = stops.indexOf(z.card);
    final hasBack =
        card.dfc &&
        card.backThumbnailUrl != null &&
        card.largeOf(FaceSide.back) != null;
    final face = hasBack ? z.face : FaceSide.front;
    final d = card.details;
    final t = _titles(d, face, hasBack, card.name, strings);
    final design = card.design;
    final image = card.largeOf(face);
    final mpcFace = image?.source == CardFace.mpc;
    return _ZoomData(
      mode: ZoomMode.cards,
      card: card,
      face: face,
      index: index,
      count: stops.length,
      title: t.title,
      otherFace: t.other,
      code: card.mpcLabel ?? card.code,
      year: d.releaseYear,
      language: card.lang,
      // FT-138 : ni cadre ni artiste, ce sont ceux de l'impression.
      frame: mpcFace
          ? null
          : strings.frameLabelOf(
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
          ? strings.zoomPersoPrinting(design.name)
          : _printingValue(d, card.set),
      artist: design != null || mpcFace ? null : d.artistOf(face),
      lowRes: card.lowRes && design == null && image?.source == null,
      current: true,
      canChange: card.identity != null,
      neighbours: [
        for (final i in [index - 1, index + 1])
          if (i >= 0 && i < stops.length)
            if (p.cardFor(stops[i])?.largeOf(FaceSide.front) case final f?
                // FT-138 : chaque image MPC vient de Google, à la demande.
                when f.source != CardFace.mpc)
              f.imageUrl,
      ],
    );
  }

  /// FT-138 : une image du catalogue, en vignette de 800 px. Ses voisines ne
  /// sont pas préchargées : chacune vient de Google, à la demande.
  static _ZoomData? _mpc(PreviewState p, PreviewCard card, AppStrings strings) {
    final image = p.zoomMpc;
    if (image == null) return null;
    final stops = p.zoomMpcImages;
    final face = p.mpc!.face;
    final names = card.mpcNames;
    final worn = face == FaceSide.back ? card.mpcBack : card.mpc;
    return _ZoomData(
      mode: ZoomMode.mpc,
      card: card,
      face: face,
      index: stops.indexOf(image),
      count: stops.length,
      title: names.length > 1
          ? names[face == FaceSide.back ? 1 : 0]
          : card.name,
      otherFace: null,
      code: image.art.legend,
      year: null,
      language: card.lang,
      frame: image.isCustomArt ? strings.mpcAlteredChip : null,
      hasBack: false,
      image: CardFace(
        side: face,
        imageUrl: image.art.largeUrl,
        source: CardFace.mpc,
      ),
      thumbnail: image.art.thumbnailUrl,
      printing: image.name,
      artist: null,
      lowRes: false,
      current: worn?.id == image.id,
      canChange: false,
      neighbours: const [],
      dpi: image.dpi,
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
    AppStrings strings,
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
    final t = _titles(d, face, hasBack, card.name, strings);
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
      // FT-118 : un artwork sans date n'a pas d'année.
      year: d.releaseYear ?? (printing.dated ? printing.releasedAt.year : null),
      language: CardLanguage.fromCode(printing.lang) ?? CardLanguage.en,
      frame: strings.frameLabel(printing),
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

  /// FT-098 (A3) : la ligne « Image » ne nomme plus la source.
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
    if (image?.source == CardFace.mpc) {
      final strings = AppStrings.of(context);
      return switch (d.dpi) {
        final dpi? => strings.mpcZoomResolution(dpi),
        null => strings.mpcZoomImage,
      };
    }
    return d.lowRes
        ? AppStrings.of(context).zoomLowRes
        : AppStrings.of(context).zoomHighRes;
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final d = widget.data;
    final words = _Words.of(d.mode, AppStrings.of(context));
    final hint = ForgeText.ui(ForgeSize.caption, color: c.fg3);
    final column = Container(
      key: ForgeKeys.zoomColumn,
      width: CardZoomView.columnWidth,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: c.sf,
        border: Border.all(color: c.fg1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(
                d.title,
                style: ForgeText.ui(
                  ForgeSize.title,
                  color: c.fg1,
                  weight: FontWeight.w700,
                ).copyWith(height: 1.2),
              ),
              if (d.otherFace case final other?)
                Text(other, style: ForgeText.ui(ForgeSize.body, color: c.fg3)),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                d.design
                    ? d.printing
                    : d.mode == ZoomMode.mpc || (d.card.hasMpc && !d.picks)
                    ? d.code
                    : zoomCodeLine(
                        code: d.code,
                        year: d.year,
                        language: d.language,
                      ),
                style: ForgeText.mono(ForgeSize.caption, color: c.fg1),
              ),
              if (d.frame case final frame?)
                Container(
                  height: 18,
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  alignment: Alignment.center,
                  color: c.sf2,
                  child: Text(
                    frame,
                    style: ForgeText.mono(
                      ForgeSize.caption,
                      color: c.fg1,
                    ).copyWith(height: 1),
                  ),
                ),
            ],
          ),
          if (d.hasBack)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ForgeSegmented<FaceSide>(
                  values: FaceSide.values,
                  selected: d.face,
                  label: (f) => f == FaceSide.front
                      ? AppStrings.of(context).zoomFrontLabel
                      : AppStrings.of(context).zoomBackLabel,
                  onChanged: widget.onFace,
                ),
                const KeyCap('↑'),
                const KeyCap('↓'),
              ],
            ),
          if (d.artist case final a?)
            Text(
              AppStrings.of(context).zoomIllustration(a),
              style: ForgeText.ui(ForgeSize.body, color: c.fg3),
            ),
          Text(
            _imageRow(),
            style: ForgeText.ui(ForgeSize.body, color: d.lowRes ? c.wa : c.fg3),
          ),
          if (d.lowRes)
            _Note(
              text: AppStrings.of(context).lowResTooltip(d.language),
              warn: true,
            )
          else if (d.card.fallback && !d.picks)
            _Note(text: AppStrings.of(context).fallbackReason),
          Container(
            height: 1,
            margin: const EdgeInsets.symmetric(vertical: 4),
            color: c.bd,
          ),
          Text(
            words.count(d.index + 1, d.count),
            style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
          ),
          if (words.pick case final pick?) ...[
            if (d.current)
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 1,
                  ),
                  color: c.fg1,
                  child: Text(
                    AppStrings.of(context).zoomSelectedLabel,
                    style: ForgeText.ui(
                      ForgeSize.caption,
                      color: c.bg,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
              )
            else
              ForgePrimaryButton.screen(
                key: ForgeKeys.zoomUse,
                label: pick.use,
                onPressed: widget.onUse,
              ),
            ForgeSecondaryButton.screen(
              key: ForgeKeys.zoomReturn,
              label: pick.back,
              onPressed: widget.onClose,
            ),
          ] else if (d.canChange)
            ForgeSecondaryButton.screen(
              key: ForgeKeys.zoomChange,
              label: AppStrings.of(context).zoomChangeLabel,
              icon: ForgeIcons.layers,
              onPressed: widget.onChange,
            ),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                Row(
                  spacing: 6,
                  children: [
                    const KeyCap('←'),
                    const KeyCap('→'),
                    Flexible(child: Text(words.step, style: hint)),
                  ],
                ),
                Row(
                  spacing: 6,
                  children: [
                    KeyCap(AppStrings.of(context).zoomEscapeKey),
                    Flexible(child: Text(words.escape, style: hint)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: CardZoomView.gap,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(ForgeRadius.card),
            boxShadow: ForgeShadow.ofColors(ForgeColors.of(context)),
          ),
          child: ZoomImage(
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
        // La colonne se centre sur la hauteur de la carte.
        column,
      ],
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
            child: Text(
              text,
              style: ForgeText.ui(ForgeSize.caption, color: c.fg2),
            ),
          ),
        ],
      ),
    );
  }
}

/// Flèche ‹ › carrée de 40 px (maquette H) : repos `sf` / `bd` / `fg1`,
/// survol à l'encre `fg1` avec icône `bg`, désactivée `fg4` à 45 %, ombre
/// Forge (FT-091).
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
                color: hot ? c.fg1 : c.sf,
                border: Border.all(color: hot ? c.fg1 : c.bd),
                boxShadow: ForgeShadow.ofColors(ForgeColors.of(context)),
              ),
              child: Icon(
                widget.icon,
                size: 20,
                color: !enabled
                    ? c.fg4
                    : hot
                    ? c.bg
                    : c.fg1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Carte 380 × 531, rayon `ForgeRadius.card` : l'image grande, ou en attendant la vignette
/// agrandie floutée avec la pastille de chargement ; en cas d'échec, la
/// vignette nette.
class ZoomImage extends StatefulWidget {
  const ZoomImage({
    super.key,
    required this.image,
    required this.thumbnail,
    required this.thumbnailImage,
    required this.lowRes,
    required this.onDecoded,
    this.pending = false,
    this.onFailed,
  });

  final Uri? image;
  final Uri? thumbnail;
  final ThumbnailImage thumbnailImage;

  /// Langue de l'image basse définition, sinon `null`.
  final CardLanguage? lowRes;
  final void Function(Uri url, Size size) onDecoded;

  /// Sans [image] : elle va venir, la vignette reste floutée (FT-140).
  final bool pending;

  /// L'image grande n'est pas venue.
  final VoidCallback? onFailed;

  @override
  State<ZoomImage> createState() => _ZoomImageState();
}

enum _Load { loading, loaded, failed }

class _ZoomImageState extends State<ZoomImage> {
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
  void didUpdateWidget(ZoomImage old) {
    super.didUpdateWidget(old);
    if (old.image != widget.image || old.pending != widget.pending) {
      _resolve();
    }
  }

  void _resolve() {
    final url = widget.image;
    _stop();
    if (url == null) {
      _load = widget.pending ? _Load.loading : _Load.failed;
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
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && widget.image == url) widget.onFailed?.call();
        });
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
        ? ColoredBox(color: c.sf2)
        : Image(
            image: widget.thumbnailImage(thumb),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => ColoredBox(color: c.sf2),
          );
    final info = _info;
    return SizedBox(
      width: CardZoomView.imageWidth,
      height: CardZoomView.imageHeight,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(ForgeRadius.card),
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
              Positioned(
                left: 0,
                right: 0,
                bottom: 18,
                child: Center(
                  child: _Pill(
                    text: AppStrings.of(context).zoomLoadingLabel,
                    spin: true,
                  ),
                ),
              ),
            ],
            if (_load == _Load.failed && widget.image != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 18,
                child: Center(
                  child: _Pill(text: AppStrings.of(context).zoomFailedLabel),
                ),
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
        boxShadow: ForgeShadow.ofColors(ForgeColors.of(context)),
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
              style: ForgeText.ui(ForgeSize.caption, color: c.tipFg),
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
