/// FT-130 (AC-9 à AC-12, AC-14) : rend un écran dans une langue et relève
/// ses textes visibles, pour comparer le français et l'anglais.
library;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/game/deck_parser.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/display_language.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/game_copy.dart';
import 'package:proxyforge/features/forge/presentation/game_presentation.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/game_scope.dart';
import 'package:proxyforge/l10n/app_strings.dart';
import 'package:proxyforge/l10n/app_strings_scope.dart';

class MockForgeCubit extends MockCubit<ForgeState> implements ForgeCubit {}

/// Ce qu'il faut pour monter un écran : sa taille, l'état du cubit, le jeu,
/// et l'écran lui-même (sous le `BlocProvider`).
class Scene {
  const Scene(
    this.name, {
    required this.size,
    required this.state,
    required this.page,
    this.game = GameId.magic,
    this.parsers = const {},
    this.showIntro = false,
    this.phonePadding = false,
    this.wrap,
    this.after,
  });

  final String name;
  final Size size;
  final ForgeState state;
  final Widget Function() page;
  final GameId game;
  final Map<GameId, DeckParser> parsers;
  final bool showIntro;

  /// Encoches d'un téléphone (barre d'état, barre d'accueil).
  final bool phonePadding;

  /// Providers en plus (le cubit des jetons de l'Accueil du téléphone).
  final Widget Function(Widget child)? wrap;

  /// Action après le montage (ouvrir le sélecteur de jeu…).
  final Future<void> Function(WidgetTester tester)? after;
}

/// Monte [scene] en [language] et rend ses textes visibles.
Future<Set<String>> renderTexts(
  WidgetTester tester,
  Scene scene,
  DisplayLanguage language,
) async {
  tester.view.physicalSize = scene.size;
  tester.view.devicePixelRatio = 1;
  if (scene.phonePadding) {
    tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
  }
  final cubit = MockForgeCubit();
  whenListen(
    cubit,
    const Stream<ForgeState>.empty(),
    initialState: scene.state,
  );
  when(() => cubit.loadRenderSample()).thenAnswer((_) async {});
  when(() => cubit.firstPrintings(any())).thenAnswer((_) async => {});
  final page = BlocProvider<ForgeCubit>.value(
    value: cubit,
    child: scene.page(),
  );
  // Une clé par langue : chaque rendu part d'un arbre neuf.
  await tester.pumpWidget(
    MaterialApp(
      key: ValueKey(language),
      debugShowCheckedModeBanner: false,
      theme: forgeTheme(Brightness.light, game: scene.game),
      builder: (context, child) => GameScope(
        game: scene.game,
        games: GameId.values,
        onSelect: (_) {},
        parsers: scene.parsers,
        parser: scene.parsers[scene.game] ?? const DecklistParser(),
        showIntro: scene.showIntro,
        onDismissIntro: () {},
        child: AppStringsScope(
          strings: AppStrings.forLanguage(language),
          child: child!,
        ),
      ),
      home: scene.wrap?.call(page) ?? page,
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  await scene.after?.call(tester);
  return visibleTexts(tester);
}

/// Textes peints (`RichText`, donc `Text` et `Text.rich`), bulles d'aide et
/// libellés pour lecteurs d'écran.
Set<String> visibleTexts(WidgetTester tester) => {
  for (final e in find.byType(RichText, skipOffstage: true).evaluate())
    (e.widget as RichText).text.toPlainText().trim(),
  for (final e in find.byType(Tooltip, skipOffstage: true).evaluate())
    ?(e.widget as Tooltip).message?.trim(),
  for (final e in find.byType(Semantics, skipOffstage: true).evaluate())
    ?(e.widget as Semantics).properties.label?.trim(),
}..removeWhere((s) => s.isEmpty);

/// Textes qui ne changent pas avec la langue : sans lettre, noms propres,
/// lignes de decklist, codes.
bool languageNeutral(String s, {Set<String> also = const {}}) {
  if (also.contains(s)) return true;
  if (!RegExp(r'\p{L}', unicode: true).hasMatch(s)) return true;
  if (_neutral.contains(s)) return true;
  // Lignes et blocs de decklist des exemples, noms de cartes des planches.
  if (s.split('\n').every((l) => _cards.contains(l.trim()))) return true;
  // Une fois retirés noms propres, codes, fichiers et chiffres, il ne
  // reste aucune lettre.
  return !RegExp(r'\p{L}', unicode: true).hasMatch(_stripNeutral(s));
}

/// Noms propres des scènes (cartes, jetons, artistes, designs) et mots
/// identiques dans les deux langues (glossaire : « upscale », « decklist »).
const List<String> _names = [
  "Nadier’s Nightblade",
  "Nadier's Nightblade",
  'Kambal, Profiteering Mayor',
  'Lightning Bolt',
  'Valki, God of Lies',
  'Jeweled Lotus',
  'Arcane Signet',
  'Treasure',
  'Soldier',
  'Randy Vargas',
  'Douglas Shuler',
  'Bolt alter',
  'Bolt foil-look',
  'proxyforge',
  'Upscale',
  'Zoom',
  'Decklist',
  'images',
  'Promo',
  'Dismiss', // texte de Flutter lui-même (A1)
  // FT-130 L3 : jetons, imprimantes et appareils des scènes, modèle
  // d'upscale, auteur, et mots identiques dans les deux langues.
  'Food',
  'Creature',
  'GB03',
  'MX06',
  'Pixel Buds',
  'realesrgan-x4plus',
  'Thiebault Matéo',
  'Silhouette',
  'Proxy',
  'Vibrance',
  'Images',
  'tickets',
  'build',
  'Scrim', // libellés de Flutter lui-même (A1)
  'Dialog',
  // FT-132 : formats de papier dans les libellés et résumés des Réglages
  // (« A4 · 210 × 297 mm », « A4 · Silhouette »).
  'A4',
  'A3',
  'Letter',
  'Tabloid',
];

final RegExp _code = RegExp(
  r'\b[A-Z0-9]{2,5}[ -][0-9]+[a-z]?\b|\b[a-z][\w-]*\.(pdf|txt|zip|png|ydk)\b|'
  r'\bdeck-test\b|\b(EN|FR|DE|ES|IT|PT|JA|KO|RU|ZHS|ZHT|PLST|BLC|ppi|px|mm|cm)\b|'
  r'\bp\. ?\d+|\bCard \d+|×\d|~?/?[\w.-]+/[\w./-]*',
);

/// FT-130 L3 : du français reste-t-il une fois retirés noms propres, codes
/// et noms de fichiers (exceptions d'AC-7) ?
bool frenchLeft(String s, bool Function(String) showsFrench) =>
    showsFrench(_stripNeutral(s));

String _stripNeutral(String s) {
  var t = s;
  for (final n in _names) {
    t = t.replaceAll(n, '');
  }
  return t.replaceAll(_code, '');
}

/// Lignes des decklists d'exemple et noms de cartes des planches d'exemple,
/// tous jeux confondus.
final Set<String> _cards = {
  for (final game in GameId.values) ...[
    for (final line in gameCopy(game).exampleDecklist.split('\n')) ...[
      line.trim(),
      line.trim().replaceFirst(RegExp(r'^\d+\s+'), ''),
    ],
    ...gameCopy(game).exampleLines.split('\n').map((l) => l.trim()),
    for (final card in showcaseFor(game)) card.name,
  ],
};

const Set<String> _neutral = {
  'proxyforge',
  'Magic',
  'Pokémon',
  'Lorcana',
  'Yu-Gi-Oh!',
  'Riftbound',
  'One Piece',
  'Decklist',
  'Deck',
  'Français',
  'English',
  'Scryfall',
  'TCGdex',
  'A4',
  'A3',
  'Letter',
  'Tabloid',
  '×2',
  '×4',
  '.txt',
  '.zip',
  '.ydk',
};
