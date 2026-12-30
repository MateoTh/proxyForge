import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/models/card_language.dart';
import '../../domain/models/source_error.dart';
import '../scryfall_throttle.dart';
import 'dreamborn_card_mapper.dart';
import '../session_memo.dart';
import 'lorcana_gateway.dart';
import 'lorcana_http.dart';

/// dreamborn.ink (FT-116, web) : la seule source Lorcana qu'un navigateur
/// peut charger (CORS ouvert, données et images). `cards.json` une fois par
/// langue et par session, en mémoire ; le cache HTTP du navigateur fait le
/// reste. `sets.json` (noms d'extension) une fois par session ; s'il échoue,
/// rien ne bloque. Pas d'en-tête User-Agent : un navigateur le refuse.
class DreambornGateway implements LorcanaGateway {
  DreambornGateway({
    required this.client,
    Clock clock = DateTime.now,
    Delay delay = realDelay,
  }) : _clock = clock,
       _delay = delay;

  static const String host = 'dreamborn.ink';
  static const Map<String, String> _headers = {'Accept': 'application/json'};
  static final Uri setsUri = Uri.https(host, '/cache/en/sets.json');

  final http.Client client;
  final Clock _clock;
  final Delay _delay;

  final Map<CardLanguage, Future<List<LorcanaCard>>> _session = {};
  Future<Map<String, String>>? _sets;

  static Uri cardsUri(CardLanguage lang) =>
      Uri.https(host, '/cache/${lang.code}/cards.json');

  @override
  String get sourceName => 'dreamborn.ink';

  @override
  String get sourceHost => host;

  @override
  List<CardLanguage> get languages => lorcanaLanguages;

  @override
  Future<List<LorcanaCard>> cards(CardLanguage lang) =>
      sessionMemo(_session, lang, () => _load(lang));

  Future<List<LorcanaCard>> _load(CardLanguage lang) async {
    final json = await _json(cardsUri(lang));
    if (json is! List) {
      throw const SourceRejected(status: 200, details: 'réponse illisible');
    }
    return dreambornCards(
      json,
      setNames: await (_sets ??= _setNames()),
      today: _clock(),
    );
  }

  /// `001` → « The First Chapter » ; vide si `sets.json` ne répond pas.
  Future<Map<String, String>> _setNames() async {
    try {
      final json = await _json(setsUri);
      return {
        if (json is List)
          for (final s in json)
            if (s is Map && s['id'] is String && s['name'] is String)
              s['id'] as String: s['name'] as String,
      };
    } on SourceError {
      return const {};
    }
  }

  Future<Object?> _json(Uri uri) async {
    final bytes = await lorcanaGet(
      client,
      uri,
      headers: _headers,
      delay: _delay,
    );
    try {
      return jsonDecode(utf8.decode(bytes, allowMalformed: true));
    } on FormatException {
      throw const SourceRejected(status: 200, details: 'réponse illisible');
    }
  }
}
