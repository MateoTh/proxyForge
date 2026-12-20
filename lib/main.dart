import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app/app.dart';
import 'app/app_info.dart';
import 'app/composition_root.dart';
import 'app/document_language.dart';
import 'app/licenses.dart';
import 'app/mobile_composition_root.dart';
import 'app/mobile_shell_page.dart';
import 'app/motion_channel.dart';
import 'app/platform.dart';
import 'app/web_composition_root.dart';
import 'app/web_home.dart';
import 'features/forge/data/image_page_renderer.dart';
import 'features/forge/data/web/browser_bindings.dart';
import 'features/forge/presentation/forge_page.dart';
import 'features/token_print/presentation/cubit/token_print_cubit.dart';
import 'features/update/update_root.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // FT-041 : version affichée lue depuis le bundle (source unique = pubspec).
  await loadAppInfo();
  // FT-036 : licences des composants embarqués (AGPL upscayl-bin, BSD modèles,
  // NOTICE) exposées dans la page de licences native.
  LicenseRegistry.addLicense(() => proxyforgeLicenses(rootBundle.loadString));
  final root = appRootFor(isWeb: kIsWeb, platform: defaultTargetPlatform);
  // EN-005 : dans un navigateur, l'interface desktop sur des fichiers
  // virtuels (sans upscale ; sorties téléchargées), quelle que soit la
  // plateforme du visiteur ; FT-086 : les écrans mobiles en fenêtre étroite.
  if (root == AppRoot.web) {
    final browser = createBrowserBindings();
    final web = await buildWebForgeCubit(browser: browser);
    unawaited(web.cubit.start());
    runApp(
      ProxyforgeApp(
        cubit: web.cubit,
        home: webHome(web.files, openUrl: browser.files.openUrl),
        // FT-130 : `<html lang>` suit la langue affichée.
        documentLanguage: writeDocumentLanguage,
      ),
    );
    return;
  }
  // EN-001 : iOS / Android montent la racine mobile (sans upscale, PDF seul,
  // sortie dans Documents) et leur propre page ; le desktop est inchangé.
  if (root == AppRoot.mobile) {
    final cubit = await buildMobileForgeCubit();
    unawaited(cubit.start());
    // FT-070 : l'Accueil oriente vers la decklist ou les jetons thermiques.
    final tokens = await buildTokenPrintCubit();
    unawaited(tokens.start());
    runApp(
      ProxyforgeApp(
        cubit: cubit,
        home: BlocProvider<TokenPrintCubit>.value(
          value: tokens,
          // FT-046 : vignettes des pages rendues depuis le plan, en isolate.
          child: const MobileShellPage(pageRenderer: ImagePageRenderer()),
        ),
      ),
    );
    return;
  }
  final cubit = await buildForgeCubit();
  unawaited(cubit.start());
  // FT-128 : « moins de mouvement » de macOS et de Windows, lu par le runner.
  final motion = SystemMotion(
    enabled: SystemMotion.readsRunner(
      isWeb: kIsWeb,
      platform: defaultTargetPlatform,
    ),
  );
  unawaited(motion.start());
  // FT-115 : recherche de mise à jour (Windows), sans l'attendre.
  runApp(
    ProxyforgeApp(
      cubit: cubit,
      home: updateHome(child: const ForgePage()),
      systemReducedMotion: motion.reduced,
    ),
  );
}
