import 'package:flutter/material.dart';

import '../theme/forge_colors.dart';
import '../theme/forge_radius.dart';
import '../theme/forge_text.dart';

/// FT-089 : tuile de carte de l'accueil web (vitrine, mosaïque, décor et
/// vignettes mobiles). Sans image, ou tant que l'image n'est pas là, ou si
/// elle échoue : un fond dessiné (dégradé 160° `sf2` → `hl`) avec le nom.
/// [loading] (mosaïque) : tant que l'image n'est pas là, fond `sf2` traversé
/// d'un reflet (fond seul si les animations sont coupées) ; l'échec garde
/// le fond dessiné.
class WebCardTile extends StatelessWidget {
  const WebCardTile({
    super.key,
    required this.name,
    required this.image,
    this.qty = 1,
    this.radius = ForgeRadius.card,
    this.nameSize = 11,
    this.loading = false,
  });

  final String name;

  /// `null` : fond dessiné seul (pas de requête).
  final ImageProvider? image;
  final int qty;
  final double radius;
  final double nameSize;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final drawn = _DrawnTile(name: name, size: nameSize);
    final waiting = loading ? const _LoadingTile() : drawn;
    final image = this.image;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: c.bd),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (image == null)
              waiting
            else
              Image(
                image: image,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                frameBuilder: (context, child, frame, sync) =>
                    frame == null && !sync ? waiting : child,
                errorBuilder: (context, error, stack) => drawn,
              ),
            if (qty > 1)
              Positioned(
                top: 5,
                right: 5,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  decoration: BoxDecoration(
                    color: c.sf,
                    borderRadius: BorderRadius.circular(ForgeRadius.pill),
                    border: Border.all(color: c.bd),
                  ),
                  child: Text(
                    '×$qty',
                    style: ForgeText.mono(
                      11,
                      color: c.fg1,
                      weight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DrawnTile extends StatelessWidget {
  const _DrawnTile({required this.name, required this.size});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          // 160° CSS : du haut, légèrement à gauche, vers le bas.
          begin: const Alignment(-.36, -1),
          end: const Alignment(.36, 1),
          colors: [c.sf2, c.hl],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Text(
            name,
            textAlign: TextAlign.center,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: ForgeText.ui(size, color: c.fg3, height: 1.25),
          ),
        ),
      ),
    );
  }
}

/// Fond `sf2` et reflet de 1,6 s ; immobile si les animations sont coupées.
class _LoadingTile extends StatelessWidget {
  const _LoadingTile();

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    if (MediaQuery.disableAnimationsOf(context)) {
      return ColoredBox(color: c.sf2);
    }
    return ColoredBox(
      color: c.sf2,
      child: _Shimmer(color: c.shim),
    );
  }
}

class _Shimmer extends StatefulWidget {
  const _Shimmer({required this.color});

  final Color color;

  @override
  State<_Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<_Shimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) {
      final t = Curves.easeInOut.transform(_controller.value);
      return FractionalTranslation(
        translation: Offset(t * 2 - 1, 0),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                widget.color.withValues(alpha: 0),
                widget.color,
                widget.color.withValues(alpha: 0),
              ],
            ),
          ),
          child: const SizedBox.expand(),
        ),
      );
    },
  );
}
