import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../cubit/forge_state.dart' show ArtCategory;
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_motion.dart';

/// FT-128 (MA3) : l'état affiché du repli d'une catégorie, à un instant.
///
/// Chaque valeur va de 0 (dépliée) à 1 (repliée) :
/// - [chevron] : demi-tour (desktop) ou quart de tour (téléphone) ;
/// - [tiles] : vignettes effacées ;
/// - [size] : largeur réduite à la bande de 36 (desktop) ou hauteur réduite
///   à la ligne de titre (téléphone) ;
/// - [strip] : bande repliée (titre vertical, fond `sf2`) visible.
///
/// [folded] est l'état du Cubit (la cible), appliqué dès le clic.
class CategoryFold {
  const CategoryFold({
    required this.folded,
    required this.moving,
    required this.reduced,
    required this.chevron,
    required this.tiles,
    required this.size,
    required this.strip,
  });

  /// Au repos.
  const CategoryFold.rest(this.folded)
    : moving = false,
      reduced = false,
      chevron = folded ? 1 : 0,
      tiles = folded ? 1 : 0,
      size = folded ? 1 : 0,
      strip = folded ? 1 : 0;

  final bool folded;
  final bool moving;
  final bool reduced;
  final double chevron;
  final double tiles;
  final double size;
  final double strip;

  double get tilesOpacity => 1 - tiles;

  /// Le contenu déplié est construit (au repos déplié, ou pendant
  /// l'animation).
  bool get showsOpen => moving || !folded;

  /// La bande repliée est construite.
  bool get showsStrip => moving || folded;

  /// « Impressions » (construite à la demande) : sa liste tant que ses
  /// vignettes se voient ; en moins de mouvement, selon la cible.
  bool get showsList => moving ? (reduced ? !folded : tiles < 1) : !folded;
}

/// Les étapes d'un sens, en millisecondes depuis le clic.
typedef _Span = (double, double);

typedef _Values = ({double chevron, double tiles, double size, double strip});

_Values _all(double v) => (chevron: v, tiles: v, size: v, strip: v);

/// FT-128 (MA3) : porte le repli des catégories ([collapsed], l'état du
/// Cubit) et le donne à [builder], image par image.
///
/// Repli (300 ms) : chevron 0–200, vignettes 0–100, taille 100–300, bande
/// repliée 200–300 ; dépliage : séquence inverse (bande 0–100, taille
/// 0–200, chevron 100–300, vignettes 200–300). Un clic pendant l'animation
/// repart des valeurs affichées vers la nouvelle cible, sans file.
/// Moins de mouvement : chevron et taille sans transition, vignettes et
/// bande en fondu de 100 ms. Contrôleurs à durée réelle (R1).
class CategoryFolds extends StatefulWidget {
  const CategoryFolds({
    super.key,
    required this.collapsed,
    required this.builder,
  });

  final Set<ArtCategory> collapsed;
  final Widget Function(
    BuildContext context,
    CategoryFold Function(ArtCategory cat) fold,
  )
  builder;

  @override
  State<CategoryFolds> createState() => _CategoryFoldsState();
}

class _CategoryFoldsState extends State<CategoryFolds>
    with TickerProviderStateMixin {
  late final Map<ArtCategory, _Fold> _folds = {
    for (final c in ArtCategory.values)
      c: _Fold(
        ForgeMotion.controller(vsync: this, duration: _Fold.total, value: 1),
        widget.collapsed.contains(c),
      ),
  };
  late final Listenable _ticks = Listenable.merge([
    for (final f in _folds.values) f.controller,
  ]);

  @override
  void didUpdateWidget(CategoryFolds old) {
    super.didUpdateWidget(old);
    for (final MapEntry(key: c, value: f) in _folds.entries) {
      final folded = widget.collapsed.contains(c);
      if (folded != f.target) {
        f.toggle(folded, reduced: ForgeMotion.reducedOf(context));
      }
    }
  }

  @override
  void dispose() {
    for (final f in _folds.values) {
      f.controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _ticks,
    builder: (context, _) => widget.builder(context, (c) => _folds[c]!.frame),
  );
}

class _Fold {
  _Fold(this.controller, this.target) : _from = _all(target ? 1 : 0);

  final AnimationController controller;
  bool target;
  bool _reduced = false;
  _Values _from;

  /// Repli complet : vignettes puis largeur (300 ms).
  static final Duration total =
      ForgeMotion.categoryTiles + ForgeMotion.categoryWidth;

  static double get _tiles => ForgeMotion.categoryTiles.inMicroseconds / 1e3;
  static double get _width => ForgeMotion.categoryWidth.inMicroseconds / 1e3;
  static double get _title => ForgeMotion.categoryTitle.inMicroseconds / 1e3;
  static double get _total => _tiles + _width;

  /// Repli : chevron et vignettes partent ensemble, puis la taille, puis la
  /// bande repliée à la fin (R6).
  static ({_Span chevron, _Span tiles, _Span size, _Span strip}) get _fold => (
    chevron: (0, _width),
    tiles: (0, _tiles),
    size: (_tiles, _total),
    strip: (_total - _title, _total),
  );

  static _Span _mirror(_Span s) => (_total - s.$2, _total - s.$1);

  bool get _moving => controller.value < 1;

  double _at(double from, double to, _Span span, double t) {
    if (from == to) return to;
    final (start, end) = span;
    final p = end <= start ? 1.0 : ((t - start) / (end - start));
    return from + (to - from) * ForgeMotion.curve.transform(p.clamp(0, 1));
  }

  _Values get _values {
    if (!_moving) return _all(target ? 1 : 0);
    final to = target ? 1.0 : 0.0;
    final t =
        controller.value * controller.duration!.inMicroseconds / 1e3; // ms
    if (_reduced) {
      final fade = (0.0, ForgeMotion.reduced.inMicroseconds / 1e3);
      return (
        chevron: to,
        tiles: _at(_from.tiles, to, fade, t),
        size: to,
        strip: _at(_from.strip, to, fade, t),
      );
    }
    final f = _fold;
    _Span span(_Span s) => target ? s : _mirror(s);
    return (
      chevron: _at(_from.chevron, to, span(f.chevron), t),
      tiles: _at(_from.tiles, to, span(f.tiles), t),
      size: _at(_from.size, to, span(f.size), t),
      strip: _at(_from.strip, to, span(f.strip), t),
    );
  }

  /// Nouvelle cible : repart des valeurs affichées.
  void toggle(bool folded, {required bool reduced}) {
    final now = _values;
    target = folded;
    _reduced = reduced;
    _from = now;
    controller.duration = reduced ? ForgeMotion.reduced : total;
    controller.forward(from: 0);
  }

  CategoryFold get frame {
    if (!_moving) return CategoryFold.rest(target);
    final v = _values;
    return CategoryFold(
      folded: target,
      moving: true,
      reduced: _reduced,
      chevron: v.chevron,
      tiles: v.tiles,
      size: v.size,
      strip: v.strip,
    );
  }
}

/// FT-128 (MA3, desktop) : une catégorie qui se replie en largeur. Le
/// contenu déplié ([open]) se réduit jusqu'à la bande de 36 ([strip]),
/// superposée à gauche ; le chevron, seul élément qui pivote, fait son
/// demi-tour en passant de la ligne de titre au haut de la bande. Au repos,
/// seul l'un des deux est construit, tel qu'avant FT-128.
class CategoryFoldBox extends StatelessWidget {
  const CategoryFoldBox({
    super.key,
    required this.fold,
    required this.open,
    required this.strip,
    this.stripWidth = defaultStripWidth,
    this.stripFadeKey,
    this.chevronKey,
  });

  final CategoryFold fold;
  final Widget Function() open;
  final Widget Function() strip;
  final Key? stripFadeKey;
  final Key? chevronKey;

  /// Largeur de la bande repliée ; FT-138 : 58 avec un sous-titre.
  final double stripWidth;
  static const double defaultStripWidth = 36;

  @override
  Widget build(BuildContext context) {
    final size = fold.size;
    return Stack(
      children: [
        if (fold.showsOpen)
          KeyedSubtree(
            key: const ValueKey('open'),
            child: _WidthFold(fold: size, min: stripWidth, child: open()),
          ),
        if (fold.showsStrip)
          KeyedSubtree(
            key: const ValueKey('strip'),
            child: Opacity(
              key: stripFadeKey,
              opacity: fold.moving ? fold.strip : 1,
              child: strip(),
            ),
          ),
        if (fold.moving)
          // Ligne de titre : (0, 2) ; haut de la bande : (10, 8).
          Positioned(
            left: lerpDouble(0, (stripWidth - 16) / 2, size),
            top: lerpDouble(2, 8, size),
            // Le clic passe au titre ou à la bande dessous.
            child: IgnorePointer(
              child: Transform.rotate(
                key: chevronKey,
                angle: math.pi * fold.chevron,
                child: Icon(
                  ForgeIcons.chevLeft,
                  size: 16,
                  color: ForgeColors.of(context).fg1,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// La largeur de son enfant, réduite vers [min] selon [fold] (0 : toute la
/// largeur, 1 : [min]), le reste rogné.
class _WidthFold extends SingleChildRenderObjectWidget {
  const _WidthFold({required this.fold, required this.min, super.child});

  final double fold;
  final double min;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderWidthFold(fold, min);

  @override
  void updateRenderObject(BuildContext context, _RenderWidthFold renderObject) {
    renderObject
      ..fold = fold
      ..min = min;
  }
}

class _RenderWidthFold extends RenderProxyBox {
  _RenderWidthFold(this._fold, this._min);

  double _fold;
  double _min;
  bool _clipped = false;
  final _clip = LayerHandle<ClipRectLayer>();

  set fold(double value) {
    if (value == _fold) return;
    _fold = value;
    markNeedsLayout();
  }

  set min(double value) {
    if (value == _min) return;
    _min = value;
    markNeedsLayout();
  }

  Size _folded(BoxConstraints constraints, Size child) {
    final target = math.min(_min, child.width);
    return constraints.constrain(
      Size(child.width - (child.width - target) * _fold, child.height),
    );
  }

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    final child = this.child;
    if (child == null) return constraints.smallest;
    return _folded(constraints, child.getDryLayout(constraints.loosen()));
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      _clipped = false;
      return;
    }
    child.layout(constraints.loosen(), parentUsesSize: true);
    size = _folded(constraints, child.size);
    _clipped = size.width < child.size.width;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) return;
    if (!_clipped) {
      _clip.layer = null;
      super.paint(context, offset);
      return;
    }
    _clip.layer = context.pushClipRect(
      needsCompositing,
      offset,
      Offset.zero & size,
      super.paint,
      oldLayer: _clip.layer,
    );
  }

  @override
  void dispose() {
    _clip.layer = null;
    super.dispose();
  }
}

/// FT-128 (MA3, téléphone) : le contenu d'une catégorie, qui se réduit en
/// hauteur jusqu'à la ligne de titre (rien sous elle) et dont les vignettes
/// s'effacent. Au repos déplié : le contenu tel qu'avant FT-128 (rien n'est
/// rogné).
class CategoryFoldBody extends StatelessWidget {
  const CategoryFoldBody({
    super.key,
    required this.fold,
    required this.child,
    this.fadeKey,
  });

  final CategoryFold fold;
  final Widget child;
  final Key? fadeKey;

  @override
  Widget build(BuildContext context) => ClipRect(
    clipBehavior: fold.moving ? Clip.hardEdge : Clip.none,
    child: Align(
      alignment: Alignment.topLeft,
      heightFactor: 1 - fold.size,
      child: Opacity(key: fadeKey, opacity: fold.tilesOpacity, child: child),
    ),
  );
}
