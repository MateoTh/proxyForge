import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/display_language.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/game_scope.dart';
import 'package:proxyforge/l10n/app_strings.dart';
import 'package:proxyforge/l10n/app_strings_scope.dart';

import 'card_search_fakes.dart';
import 'forge_fakes.dart';
import 'web_home_support.dart';

/// FT-140 : l'accueil avec un vrai Cubit et une recherche scriptée.
/// [phone] : l'accueil du téléphone ([isWeb] : le web étroit).
Future<ForgeCubit> pumpCardSearch(
  WidgetTester tester, {
  required FakeCardSearch? search,
  Size size = const Size(1280, 800),
  bool isWeb = false,
  bool phone = false,
  String? text,
  Brightness brightness = Brightness.light,
  DisplayLanguage language = DisplayLanguage.fr,
  TargetPlatform? platform,
  ImageProvider Function(Uri url)? thumbnails,
  GlobalKey? boundary,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = ForgeHarness()..search = search;
  final cubit = h.build();
  addTearDown(cubit.close);
  await cubit.start();
  cubit.setPaper(PaperSize.a4);
  cubit.dismissGameIntro();
  if (text != null) cubit.pasteText(text);
  final image = thumbnails ?? ThumbLog().call;
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: forgeTheme(brightness, game: GameId.magic).copyWith(
        platform:
            platform ?? (phone ? TargetPlatform.iOS : TargetPlatform.macOS),
      ),
      builder: (context, child) => RepaintBoundary(
        key: boundary,
        child: BlocBuilder<ForgeCubit, ForgeState>(
          bloc: cubit,
          builder: (context, _) => GameScope(
            game: GameId.magic,
            games: const [GameId.magic, GameId.pokemon],
            onSelect: (_) {},
            cardSearch: cubit.game.search != null,
            child: AppStringsScope(
              strings: AppStrings.forLanguage(language),
              child: child!,
            ),
          ),
        ),
      ),
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: phone
            ? MobileForgePage(
                isWeb: isWeb,
                thumbnailImage: image,
                onHome: isWeb ? null : () {},
              )
            : ForgePage(isWeb: isWeb, thumbnailImage: image),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 400));
  return cubit;
}

/// Tape [text] dans le champ de recherche et attend la réponse.
Future<void> typeSearch(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(ForgeKeys.cardSearchField), text);
  await tester.pump(const Duration(milliseconds: 250));
  await tester.pump();
  await tester.pump();
}

/// L'état du Cubit arrive, la ligne ajoutée se mesure à l'image d'après,
/// puis le défilement et le message finissent leur mouvement.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump();
}
