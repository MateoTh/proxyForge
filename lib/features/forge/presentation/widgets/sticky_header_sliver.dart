import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

enum _Slot { header, body }

/// FT-138 : une section de la bande horizontale dont l'en-tête suit le
/// défilement (la mention de la source reste visible). [header] est posé
/// par-dessus [body], qui lui laisse sa hauteur ; il s'arrête à [inset] du
/// bord gauche et repart avec la fin de la section. La section est au moins
/// aussi large que son en-tête.
class StickyHeaderSliver
    extends SlottedMultiChildRenderObjectWidget<_Slot, RenderObject> {
  const StickyHeaderSliver({
    super.key,
    required this.header,
    required this.body,
    required this.inset,
  });

  final Widget header;
  final Widget body;
  final double inset;

  /// Le défilement qui pose le début de la section de [context] au bord.
  static double startOffset(BuildContext context) {
    final sliver = context.findRenderObject()! as _RenderStickyHeader;
    return sliver.constraints.precedingScrollExtent - sliver._inset;
  }

  /// Le défilement, au plus près de [from], qui montre l'en-tête de la
  /// section de [context] en entier.
  static double revealOffset(BuildContext context, {required double from}) {
    final sliver = context.findRenderObject()! as _RenderStickyHeader;
    final c = sliver.constraints;
    final start = c.precedingScrollExtent - sliver._inset;
    final end =
        start +
        sliver._header.size.width +
        2 * sliver._inset -
        c.viewportMainAxisExtent;
    return from < end ? end : from;
  }

  @override
  Iterable<_Slot> get slots => _Slot.values;

  @override
  Widget childForSlot(_Slot slot) => switch (slot) {
    _Slot.header => header,
    _Slot.body => body,
  };

  @override
  SlottedContainerRenderObjectMixin<_Slot, RenderObject> createRenderObject(
    BuildContext context,
  ) => _RenderStickyHeader(inset);

  @override
  void updateRenderObject(
    BuildContext context,
    // ignore: library_private_types_in_public_api
    _RenderStickyHeader renderObject,
  ) => renderObject.inset = inset;
}

class _RenderStickyHeader extends RenderSliver
    with
        SlottedContainerRenderObjectMixin<_Slot, RenderObject>,
        RenderSliverHelpers {
  _RenderStickyHeader(this._inset);

  double _inset;
  set inset(double value) {
    if (value == _inset) return;
    _inset = value;
    markNeedsLayout();
  }

  /// Position de l'en-tête depuis le début peint de la section.
  double _headerX = 0;

  RenderBox get _header => childForSlot(_Slot.header)! as RenderBox;
  RenderSliver get _body => childForSlot(_Slot.body)! as RenderSliver;

  @override
  void performLayout() {
    final c = constraints;
    _header.layout(
      BoxConstraints(
        maxWidth: math.max(0, c.viewportMainAxisExtent - 2 * _inset),
        maxHeight: c.crossAxisExtent,
      ),
      parentUsesSize: true,
    );
    _body.layout(c, parentUsesSize: true);
    final body = _body.geometry!;
    if (body.scrollOffsetCorrection != null) {
      geometry = SliverGeometry(
        scrollOffsetCorrection: body.scrollOffsetCorrection,
      );
      return;
    }
    final width = _header.size.width;
    final extent = math.max(body.scrollExtent, width);
    final before = c.viewportMainAxisExtent - c.remainingPaintExtent;
    _headerX = math.min(
      math.max(0, _inset - before),
      extent - c.scrollOffset - width,
    );
    geometry = SliverGeometry(
      scrollExtent: extent,
      paintExtent: calculatePaintOffset(c, from: 0, to: extent),
      cacheExtent: calculateCacheOffset(c, from: 0, to: extent),
      maxPaintExtent: extent,
      hasVisualOverflow: true,
    );
  }

  @override
  double childMainAxisPosition(RenderObject child) =>
      child == _header ? _headerX : 0;

  @override
  double? childScrollOffset(RenderObject child) =>
      child == _header ? constraints.scrollOffset + _headerX : 0;

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) {
    if (child == _header) {
      applyPaintTransformForBoxChild(_header, transform);
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!geometry!.visible) return;
    if (_body.geometry!.visible) context.paintChild(_body, offset);
    context.paintChild(_header, offset + Offset(_headerX, 0));
  }

  @override
  bool hitTestChildren(
    SliverHitTestResult result, {
    required double mainAxisPosition,
    required double crossAxisPosition,
  }) =>
      hitTestBoxChild(
        BoxHitTestResult.wrap(result),
        _header,
        mainAxisPosition: mainAxisPosition,
        crossAxisPosition: crossAxisPosition,
      ) ||
      _body.hitTest(
        result,
        mainAxisPosition: mainAxisPosition,
        crossAxisPosition: crossAxisPosition,
      );
}
