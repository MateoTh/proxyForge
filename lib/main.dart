import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'app/app.dart';
import 'app/app_info.dart';
import 'app/composition_root.dart';
import 'app/licenses.dart';
import 'app/mobile_composition_root.dart';
import 'app/platform.dart';
import 'features/forge/data/image_page_renderer.dart';
import 'features/forge/presentation/mobile/mobile_forge_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // FT-041 : version affichée lue depuis le bundle (source unique = pubspec).
  await loadAppInfo();
  // FT-036 : licences des composants embarqués (AGPL upscayl-bin, BSD modèles,
  // NOTICE) exposées dans la page de licences native.
  LicenseRegistry.addLicense(() => proxyforgeLicenses(rootBundle.loadString));
  // EN-001 : iOS / Android montent la racine mobile (sans upscale, PDF seul,
  // sortie dans Documents) et leur propre page ; le desktop est inchangé.
  if (isMobilePlatform(defaultTargetPlatform)) {
    final cubit = await buildMobileForgeCubit();
    unawaited(cubit.start());
    runApp(
      ProxyforgeApp(
        cubit: cubit,
        // FT-046 : vignettes des pages rendues depuis le plan, en isolate.
        home: const MobileForgePage(pageRenderer: ImagePageRenderer()),
      ),
    );
    return;
  }
  final cubit = await buildForgeCubit();
  unawaited(cubit.start());
  runApp(ProxyforgeApp(cubit: cubit));
}
