import 'package:flutter/material.dart';

import '../../domain/game/game_id.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_motion.dart';

/// FT-128 L3 : clés de test de MA10 (traits de l'accueil redessinés).
abstract final class ThemeMotionKeys {
  /// Calque des anciens traits, effacés par le bas.
  static const strokesOut = Key('motion.strokes.out');

  /// Calque des nouveaux traits, redessinés de bas en haut.
  static const strokesIn = Key('motion.strokes.in');
}

/// FT-128 (R3) : l'unique fondu de thème de l'app, pour MA10 (changement de
/// jeu : l'accent est dans le thème) et MA14 (changement de thème du
/// système). Posé dans `MaterialApp.builder`, sous `MotionScope`, au-dessus
/// du navigateur (dialogues et feuilles compris) ; le `MaterialApp` ne
/// s'anime plus lui-même (`AnimationStyle.noAnimation`).
///
/// Pourquoi pas `themeAnimationStyle` : l'`AnimatedTheme` de `MaterialApp`
/// tourne sur un contrôleur `AnimationBehavior.normal`, que Flutter réduit à
/// 5 % de sa durée sous `disableAnimations` (5 ms au lieu de 100) ; R1 veut
/// des durées réelles. Ici : `ForgeMotion.controller` (préservé).
///
/// Le thème cible est celui que `MaterialApp` donne déjà (`Theme.of`) :
/// le fondu part des couleurs affichées (un second changement en cours de
/// fondu repart de là, sans saut) et dure [durationFor].
class ThemeFade extends StatefulWidget {
  const ThemeFade({super.key, required this.game, required this.child});

  /// Le jeu courant : son changement est MA10 (250 ms).
  final GameId game;
  final Widget child;

  /// R3 : 250 ms si le jeu change (avec ou sans la luminosité), 200 ms si
  /// seule la luminosité change ; 100 ms en moins de mouvement.
  static Duration durationFor({
    required bool game,
    required bool brightness,
    required bool reduced,
  }) => ForgeMotion.pick(
    game ? ForgeMotion.gameColors : ForgeMotion.theme,
    reduced: reduced,
  );

  /// La cible du fondu en cours (ou le thème au repos) : couleurs finales et
  /// jeu. `null` sans [ThemeFade] (tests qui montent un `MaterialApp` nu).
  static ({ForgeColors colors, GameId game})? maybeTargetOf(
    BuildContext context,
  ) {
    final t = context.dependOnInheritedWidgetOfExactType<_ThemeTarget>();
    return t == null ? null : (colors: t.colors, game: t.game);
  }

  @override
  State<ThemeFade> createState() => _ThemeFadeState();
}

class _ThemeFadeState extends State<ThemeFade>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = ForgeMotion.controller(
    vsync: this,
    duration: ForgeMotion.theme,
    value: 1,
  );
  ThemeData? _from;
  late ThemeData _to;
  late GameId _game;
  late Brightness _brightness;
  var _ready = false;
  var _gameFading = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(ThemeFade oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  /// Le thème affiché à cet instant.
  ThemeData get _shown {
    final from = _from;
    if (from == null || _controller.value >= 1) return _to;
    return ThemeData.lerp(
      from,
      _to,
      ForgeMotion.curve.transform(_controller.value),
    );
  }

  void _sync() {
    final target = Theme.of(context);
    final brightness = target.brightness;
    if (!_ready) {
      _ready = true;
    } else {
      // Un jeu qui change encore (fondu en cours) garde ses 250 ms.
      final game =
          widget.game != _game || (_gameFading && _controller.value < 1);
      final light = brightness != _brightness;
      if (game || light) {
        _from = _shown;
        _controller.duration = ThemeFade.durationFor(
          game: game,
          brightness: light,
          reduced: ForgeMotion.reducedOf(context),
        );
        _gameFading = game;
        _to = target;
        _game = widget.game;
        _brightness = brightness;
        _controller.forward(from: 0);
        return;
      }
    }
    // Même jeu, même luminosité : le thème cible est seulement reconstruit.
    _to = target;
    _game = widget.game;
    _brightness = brightness;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) => Theme(
      data: _shown,
      child: _ThemeTarget(
        colors: _to.extension<ForgeColors>()!,
        game: _game,
        child: child!,
      ),
    ),
    child: widget.child,
  );
}

class _ThemeTarget extends InheritedWidget {
  const _ThemeTarget({
    required this.colors,
    required this.game,
    required super.child,
  });

  final ForgeColors colors;
  final GameId game;

  @override
  bool updateShouldNotify(_ThemeTarget old) =>
      !identical(colors, old.colors) || game != old.game;
}

/// FT-128 (MA10) : rogne un calque de traits — [top] et [bottom] : part de
/// la hauteur masquée en haut et en bas (0 : rien de masqué). Aucune taille
/// ne change : seul le dessin est rogné.
class StrokeClip extends CustomClipper<Rect> {
  const StrokeClip({this.top = 0, this.bottom = 0});

  final double top;
  final double bottom;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(
    0,
    size.height * top,
    size.width,
    size.height * (1 - bottom),
  );

  @override
  bool shouldReclip(StrokeClip old) => top != old.top || bottom != old.bottom;
}
