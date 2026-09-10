import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'app/app.dart';
import 'app/composition_root.dart';
import 'app/licenses.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // FT-036 : licences des composants embarqués (AGPL upscayl-bin, BSD modèles,
  // NOTICE) exposées dans la page de licences native.
  LicenseRegistry.addLicense(() => proxyforgeLicenses(rootBundle.loadString));
  final cubit = await buildForgeCubit();
  unawaited(cubit.start());
  runApp(ProxyforgeApp(cubit: cubit));
}
