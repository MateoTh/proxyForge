import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/forge/presentation/cubit/forge_cubit.dart';
import '../features/forge/presentation/cubit/forge_state.dart';
import '../features/forge/presentation/forge_page.dart';
import '../features/forge/presentation/theme/forge_theme.dart';
import '../features/forge/presentation/widgets/card_format_scope.dart';
import '../features/forge/presentation/widgets/game_scope.dart';

class ProxyforgeApp extends StatelessWidget {
  const ProxyforgeApp({super.key, required this.cubit, this.home});

  final ForgeCubit cubit;

  /// Page montée sous le `BlocProvider` ; `null` : la page desktop.
  /// La racine mobile (EN-001) passe la sienne.
  final Widget? home;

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
        // EN-006 : le format de carte du jeu, pour toutes les routes
        // (dialogues compris).
        builder: (context, child) => CardFormatScope(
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
        home: BlocProvider<ForgeCubit>.value(
          value: cubit,
          child: home ?? const ForgePage(),
        ),
      ),
    );
  }
}
