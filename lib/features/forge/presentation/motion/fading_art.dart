import 'package:flutter/widgets.dart';

import '../theme/forge_motion.dart';
import '../theme/forge_radius.dart';
import '../widgets/skeleton.dart';

/// FT-128 (MA1) : l'image d'un exemplaire. Quand son **art** change
/// ([artId] : impression ou design), l'ancienne image reste en dessous
/// jusqu'au décodage de la nouvelle, puis la nouvelle apparaît en fondu
/// ([duration]), après [delay] (la vague de « Appliquer aux N »). Un
/// changement d'image sans changement d'art (langue, recto / verso) garde
/// le comportement d'avant : la nouvelle image remplace l'ancienne, avec
/// le squelette le temps du chargement (R5).
class FadingArt extends StatefulWidget {
  const FadingArt({
    super.key,
    required this.artId,
    required this.image,
    required this.duration,
    required this.fadeKey,
    required this.previousKey,
    this.delay = Duration.zero,
  });

  final Object? artId;
  final ImageProvider? image;
  final Duration duration;
  final Duration delay;
  final Key fadeKey;
  final Key previousKey;

  @override
  State<FadingArt> createState() => _FadingArtState();
}

class _FadingArtState extends State<FadingArt>
    with SingleTickerProviderStateMixin {
  /// Le retard de la vague fait partie de l'animation (un intervalle en
  /// tête) : chaque exemplaire part à l'heure exacte, quelle que soit la
  /// cadence des images.
  late final AnimationController _controller = ForgeMotion.controller(
    vsync: this,
    duration: const Duration(milliseconds: 1),
    value: 1,
  );
  late Animation<double> _opacity = _curved(Duration.zero, widget.duration);

  /// L'image remplacée, le temps du fondu.
  ImageProvider? _previous;

  /// La nouvelle image est décodée.
  bool _ready = false;

  Animation<double> _curved(Duration delay, Duration fade) {
    final total = delay + fade;
    final start = total == Duration.zero
        ? 0.0
        : delay.inMicroseconds / total.inMicroseconds;
    return CurvedAnimation(
      parent: _controller,
      curve: Interval(start, 1, curve: ForgeMotion.curve),
    );
  }

  @override
  void initState() {
    super.initState();
    // Le fondu fini (valeur 1, sans attendre l'image d'après où Flutter
    // le déclare terminé), l'ancienne image s'en va.
    _controller.addListener(() {
      if (_controller.value == 1 && _previous != null) {
        setState(() => _previous = null);
      }
    });
  }

  @override
  void didUpdateWidget(FadingArt old) {
    super.didUpdateWidget(old);
    if (widget.artId == old.artId) return;
    final from = old.image;
    if (from == null || widget.image == null) {
      _controller.stop();
      _controller.value = 1;
      _previous = null;
      return;
    }
    // Ce qui se voit dessus devient le dessous : l'image en cours de fondu
    // si son fondu a commencé, sinon celle d'avant.
    if (_previous == null || _opacity.value > 0) _previous = from;
    _controller.stop();
    _controller.value = 0;
    final total = widget.delay + widget.duration;
    _controller.duration = total == Duration.zero
        ? const Duration(milliseconds: 1)
        : total;
    _opacity = _curved(widget.delay, widget.duration);
    _ready = false;
  }

  void _decoded() {
    if (!mounted || _ready || _previous == null) return;
    _ready = true;
    if (!_controller.isAnimating && _controller.value == 0) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = widget.image;
    final fading = _previous != null;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_previous case final previous?)
          KeyedSubtree(
            key: widget.previousKey,
            child: Image(
              image: previous,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        FadeTransition(
          key: widget.fadeKey,
          opacity: _opacity,
          child: image == null
              ? const SizedBox.shrink()
              : Image(
                  image: image,
                  fit: BoxFit.cover,
                  frameBuilder: (context, child, frame, wasSync) {
                    final shown = frame != null || wasSync;
                    if (shown && fading && !_ready) {
                      WidgetsBinding.instance.addPostFrameCallback(
                        (_) => _decoded(),
                      );
                    }
                    if (shown) return child;
                    // Pendant un fondu, l'ancienne image tient la place.
                    return fading
                        ? const SizedBox.shrink()
                        : const SkeletonBox(radius: ForgeRadius.none);
                  },
                  errorBuilder: (_, _, _) {
                    if (fading && !_ready) {
                      WidgetsBinding.instance.addPostFrameCallback(
                        (_) => _decoded(),
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
        ),
      ],
    );
  }
}
