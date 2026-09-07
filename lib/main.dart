import 'dart:async';

import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/composition_root.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final cubit = await buildForgeCubit();
  unawaited(cubit.start());
  runApp(ProxyforgeApp(cubit: cubit));
}
