import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/forge/domain/models/display_language.dart';
import '../features/forge/presentation/cubit/forge_cubit.dart';
import '../features/forge/presentation/cubit/forge_state.dart';
import '../features/forge/presentation/forge_page.dart';
import '../features/forge/presentation/motion/theme_motion.dart';
import '../features/forge/presentation/theme/forge_motion.dart';
import '../features/forge/presentation/theme/forge_theme.dart';
import '../features/forge/presentation/widgets/card_format_scope.dart';
import '../features/forge/presentation/widgets/game_scope.dart';
import '../l10n/app_strings.dart';
import '../l10n/app_strings_scope.dart';

class ProxyforgeApp extends StatefulWidget {
  const ProxyforgeApp({
    super.key,
    required this.cubit,
    this.home,
    this.systemReducedMotion,
    this.documentLanguage,
  });

  final ForgeCubit cubit;

  /// Page montée sous le `BlocProvider` ; `null` : la page desktop.
  /// La racine mobile (EN-001) passe la sienne.
  final Widget? home;

  /// FT-128 : « moins de mouvement » lu par le runner de macOS et de
  /// Windows (`SystemMotion`) ; `null` : seuls les drapeaux de Flutter.
  final ValueListenable<bool>? systemReducedMotion;

  /// FT-130 (AC-5) : reçoit le code de la langue affichée à chaque
  /// changement — le web y écrit l'attribut `lang` de `<html>` ; `null`
  /// ailleurs.
  final ValueChanged<String>? documentLanguage;

  @override
  State<ProxyforgeApp> createState() => _ProxyforgeAppState();
}

class _ProxyforgeAppState extends State<ProxyforgeApp>
    with WidgetsBindingObserver {
  ForgeCubit get cubit => widget.cubit;

  /// Dernier code passé à [ProxyforgeApp.documentLanguage].
  String? _documentLanguage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// FT-130 (R6) : sans choix, la langue suit celle du système en direct.
  @override
  void didChangeLocales(List<Locale>? locales) => setState(() {});

  /// FT-130 (AC-1) : le choix des Réglages, sinon la première langue connue
  /// du système ou du navigateur, sinon l'anglais.
  DisplayLanguage _language(ForgeState state) =>
      state.settings.displayLanguage ??
      resolveDisplayLanguage(
        WidgetsBinding.instance.platformDispatcher.locales.map(
          (l) => l.languageCode,
        ),
      );

  void _syncDocumentLanguage(DisplayLanguage language) {
    final write = widget.documentLanguage;
    if (write == null || _documentLanguage == language.code) return;
    _documentLanguage = language.code;
    WidgetsBinding.instance.addPostFrameCallback((_) => write(language.code));
  }

  /// FT-128 (R2) : l'état « moins de mouvement » de l'app, posé sous
  /// `MaterialApp` pour toutes les routes, dialogues compris.
  Widget _motion(BuildContext context, Widget child) {
    bool reduced(bool system) =>
        (MediaQuery.maybeReduceMotionOf(context) ?? false) ||
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ||
        system;
    final system = widget.systemReducedMotion;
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
          a.settings.gameIntroSeen != b.settings.gameIntroSeen ||
          a.settings.displayLanguage != b.settings.displayLanguage,
      builder: (context, state) {
        final language = _language(state);
        _syncDocumentLanguage(language);
        // FT-130 : les détails d'étape d'En cours, écrits par le cubit.
        cubit.strings = AppStrings.forLanguage(language);
        return MaterialApp(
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
                  mpc: cubit.game.mpc != null,
                  cardSearch: cubit.game.search != null,
                  showIntro: !state.settings.gameIntroSeen,
                  onDismissIntro: cubit.dismissGameIntro,
                  // FT-130 : les textes de la langue affichée, pour toutes les
                  // routes (dialogues et feuilles compris).
                  child: AppStringsScope(
                    strings: AppStrings.forLanguage(language),
                    child: child!,
                  ),
                ),
              ),
            ),
          ),
          home: BlocProvider<ForgeCubit>.value(
            value: cubit,
            child: widget.home ?? const ForgePage(),
          ),
        );
      },
    );
  }
}
