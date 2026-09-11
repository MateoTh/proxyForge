import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/forge/presentation/cubit/forge_cubit.dart';
import '../features/forge/presentation/forge_page.dart';
import '../features/forge/presentation/theme/forge_theme.dart';

class ProxyforgeApp extends StatelessWidget {
  const ProxyforgeApp({super.key, required this.cubit, this.home});

  final ForgeCubit cubit;

  /// Page montée sous le `BlocProvider` ; `null` : la page desktop.
  /// La racine mobile (EN-001) passe la sienne.
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'proxyforge',
      debugShowCheckedModeBanner: false,
      theme: forgeTheme(Brightness.light),
      darkTheme: forgeTheme(Brightness.dark),
      themeMode: ThemeMode.system,
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: home ?? const ForgePage(),
      ),
    );
  }
}
