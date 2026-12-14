import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../theme/forge_colors.dart';

/// Bande horizontale défilable à la souris (panneaux Impressions et Dos) :
/// ascenseur toujours visible, molette verticale convertie en défilement
/// horizontal, glisser-déposer à la souris. Flutter n'offre ni l'un ni
/// l'autre par défaut pour une liste horizontale sur desktop.
class HorizontalStrip extends StatefulWidget {
  const HorizontalStrip({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.separatorWidth = 14,
    this.slivers,
    // 14 / 10 au lieu de 16 / 8 : l'ascenseur (5 px, à 3 px du bas) loge
    // dans la marge basse sans rogner les tuiles d'impression (238 px).
    this.padding = const EdgeInsets.fromLTRB(28, 14, 28, 10),
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double separatorWidth;
  final EdgeInsets padding;

  /// FT-123 : la bande en slivers (catégories du panneau) au lieu des
  /// éléments ; [itemCount] et [itemBuilder] sont alors ignorés.
  final List<Widget>? slivers;

  /// FT-123 : la bande en slivers, même défilement à la souris.
  const HorizontalStrip.slivers({
    super.key,
    required List<Widget> this.slivers,
    this.padding = const EdgeInsets.fromLTRB(28, 14, 28, 10),
  }) : itemCount = 0,
       itemBuilder = _none,
       separatorWidth = 0;

  static Widget _none(BuildContext context, int index) =>
      const SizedBox.shrink();

  @override
  State<HorizontalStrip> createState() => _HorizontalStripState();
}

class _HorizontalStripState extends State<HorizontalStrip> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || !_controller.hasClients) return;
    final delta = event.scrollDelta;
    // Le pad envoie déjà du dx : on ne convertit que la molette verticale.
    if (delta.dy == 0 || delta.dx.abs() >= delta.dy.abs()) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      final position = _controller.position;
      final target = (position.pixels + delta.dy).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      );
      if (target != position.pixels) position.jumpTo(target);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Listener(
      onPointerSignal: _onPointerSignal,
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(
          scrollbars: false,
          dragDevices: {...PointerDeviceKind.values},
        ),
        child: RawScrollbar(
          controller: _controller,
          thumbVisibility: true,
          thickness: 5,
          thumbColor: c.bd,
          padding: const EdgeInsets.fromLTRB(28, 0, 28, 3),
          child: switch (widget.slivers) {
            final slivers? => CustomScrollView(
              controller: _controller,
              scrollDirection: Axis.horizontal,
              slivers: [
                SliverPadding(
                  padding: widget.padding,
                  sliver: SliverMainAxisGroup(slivers: slivers),
                ),
              ],
            ),
            null => ListView.separated(
              controller: _controller,
              scrollDirection: Axis.horizontal,
              padding: widget.padding,
              itemCount: widget.itemCount,
              separatorBuilder: (_, _) =>
                  SizedBox(width: widget.separatorWidth),
              itemBuilder: widget.itemBuilder,
            ),
          },
        ),
      ),
    );
  }
}
