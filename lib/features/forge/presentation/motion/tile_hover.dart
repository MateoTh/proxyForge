import 'package:flutter/material.dart';

import '../theme/forge_colors.dart';
import '../theme/forge_motion.dart';
import '../theme/forge_shadow.dart';
import 'motion_value.dart';

/// FT-128 (MA11) : une vignette de la bande d'arts survolée à la souris se
/// lève de 3 px avec une ombre courte (150 ms) ; touchée, elle passe à
/// 0,85 d'opacité pendant l'appui (100 ms), puis revient (150 ms), sans
/// levée ni ombre. Moins de mouvement : ni levée ni ombre.
class TileHover extends StatelessWidget {
  const TileHover({
    super.key,
    required this.hover,
    required this.pressed,
    required this.radius,
    required this.liftKey,
    required this.shadowKey,
    required this.pressKey,
    required this.child,
  });

  final bool hover;
  final bool pressed;
  final BorderRadius radius;
  final Key liftKey;
  final Key shadowKey;
  final Key pressKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduced = ForgeMotion.reducedOf(context);
    final shadow = ForgeShadow.hoverOfColors(ForgeColors.of(context));
    return MotionValue(
      value: pressed ? 1 : 0,
      duration: pressed ? ForgeMotion.pressIn : ForgeMotion.pressOut,
      builder: (context, press, child) => Opacity(
        key: pressKey,
        opacity: 1 - (1 - ForgeMotion.pressOpacity) * press,
        child: child,
      ),
      child: MotionValue(
        value: hover && !reduced ? 1 : 0,
        duration: reduced ? Duration.zero : ForgeMotion.hover,
        builder: (context, lift, child) => Transform.translate(
          key: liftKey,
          offset: Offset(0, -ForgeMotion.hoverLift * lift),
          child: DecoratedBox(
            key: shadowKey,
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: lift <= 0
                  ? const []
                  : [
                      shadow.copyWith(
                        color: shadow.color.withValues(
                          alpha: shadow.color.a * lift,
                        ),
                      ),
                    ],
            ),
            child: child,
          ),
        ),
        child: child,
      ),
    );
  }
}
