import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/forge/presentation/cubit/forge_cubit.dart';
import '../features/forge/presentation/cubit/forge_state.dart';
import '../features/forge/presentation/forge_page.dart';
import '../features/forge/presentation/motion/theme_motion.dart';
import '../features/forge/presentation/theme/forge_motion.dart';
import '../features/forge/presentation/theme/forge_theme.dart';
import '../features/forge/presentation/widgets/card_format_scope.dart';
import '../features/forge/presentation/widgets/game_scope.dart';

class ProxyforgeApp extends StatelessWidget {
  const ProxyforgeApp({
    super.key,
    required this.cubit,
    this.home,
    this.systemReducedMotion,
  });

  final ForgeCubit cubit;

  /// Page montée sous le `BlocProvider` ; `null` : la page desktop.
  /// La racine mobile (EN-001) passe la sienne.
  final Widget? home;

  /// FT-128 : « moins de mouvement » lu par le runner de macOS et de
  /// Windows (`SystemMotion`) ; `null` : seuls les drapeaux de Flutter.
  final ValueListenable<bool>? systemReducedMotion;

  /// FT-128 (R2) : l'état « moins de mouvement » de l'app, posé sous
  /// `MaterialApp` pour toutes les routes, dialogues compris.
  Widget _motion(BuildContext context, Widget child) {
    bool reduced(bool system) =>
        (MediaQuery.maybeReduceMotionOf(context) ?? false) ||
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ||
        system;
    final system = systemReducedMotion;
    if (system == null) {
      return MotionScope(reduced: reduced(false), child: child);
    }
    return ValueListenableBuilder<bool>(
      valueListenable: system,
      builder: (context, value, child) =>
          MotionScope(reduced: reduced(value), child: child!),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    // FT-114 : l'accent et le format suivent le jeu choisi à l'accueil.
    return BlocBuilder<ForgeCubit, ForgeState>(
      bloc: cubit,
      buildWhen: (a, b) =>
          a.settings.game != b.settings.game ||
          a.settings.gameIntroSeen != b.settings.gameIntroSeen,
      builder: (context, state) => MaterialApp(
        title: 'proxyforge',
        debugShowCheckedModeBanner: false,
        theme: forgeTheme(Brightness.light, game: cubit.game.id),
        darkTheme: forgeTheme(Brightness.dark, game: cubit.game.id),
        themeMode: ThemeMode.system,
        // FT-128 (R3, R1) : le fondu de thème (MA10, MA14) est ThemeFade,
        // dans builder: — 250 ms au changement de jeu, 200 ms à celui de la
        // luminosité, 100 ms en moins de mouvement, à durée réelle même
        // sous disableAnimations ; celui de MaterialApp est coupé.
        themeAnimationStyle: AnimationStyle.noAnimation,
        // EN-006 : le format de carte du jeu, pour toutes les routes
        // (dialogues compris).
        builder: (context, child) => _motion(
          context,
          ThemeFade(
            game: cubit.game.id,
            child: CardFormatScope(
              format: cubit.game.format,
              child: GameScope(
                game: cubit.game.id,
                games: cubit.games,
                onSelect: cubit.selectGame,
                parser: cubit.game.parser,
                parsers: cubit.parsers,
                languages: cubit.game.languages,
                showIntro: !state.settings.gameIntroSeen,
                onDismissIntro: cubit.dismissGameIntro,
                child: child!,
              ),
            ),
          ),
        ),
        home: BlocProvider<ForgeCubit>.value(
          value: cubit,
          child: home ?? const ForgePage(),
        ),
      ),
    );
  }
}
