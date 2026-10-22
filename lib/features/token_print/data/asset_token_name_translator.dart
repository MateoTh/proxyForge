import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import '../domain/token_name_translator.dart';

/// Dictionnaire des noms de jetons français (FT-075), livré dans les assets.
/// Absent ou illisible → dictionnaire vide : la recherche reste anglaise.
Future<TokenNameTranslator> loadTokenNameTranslator(
  AssetBundle bundle, {
  String path = 'assets/token_names_fr.json',
}) async {
  try {
    final json = jsonDecode(await bundle.loadString(path));
    if (json is Map<String, Object?>) return TokenNameTranslator.fromJson(json);
  } on Object {
    // Recherche anglaise seule.
  }
  return const TokenNameTranslator({});
}
