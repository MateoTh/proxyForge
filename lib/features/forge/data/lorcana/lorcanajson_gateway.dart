import 'dart:convert';
import 'dart:isolate';

import 'package:http/http.dart' as http;

import '../../domain/models/card_language.dart';
import '../../domain/models/source_error.dart';
import '../magic/http_scryfall_gateway.dart' show HttpScryfallGateway;
import '../scryfall_throttle.dart';
import '../session_memo.dart';
import 'lorcana_gateway.dart';
import 'lorcana_http.dart';
import 'lorcana_index_store.dart';
import 'lorcanajson_card_mapper.dart';

/// LorcanaJSON (FT-116, desktop et mobile) : un index par langue
/// (`allCards.json`, 10 Mo, 1,7 Mo une fois compressé par le serveur), gardé sur disque par [store].
///
/// Une fois par session et par langue, `metadata.json` (90 octets) dit si
/// l'index gardé est à jour (`generatedOn`) ; sinon il est retéléchargé et
/// remplacé. `metadata.json` injoignable : l'index gardé sert quand même,
/// Lorcana se résout donc hors ligne. Ni index ni réseau : `SourceError`.
/// Le JSON est décodé hors du fil de l'interface. Les images sont celles de
/// Ravensburger, telles que l'index les donne.
class LorcanaJsonGateway implements LorcanaGateway {
  LorcanaJsonGateway({
    required this.client,
    required this.store,
    Clock clock = DateTime.now,
    Delay delay = realDelay,
  }) : _clock = clock,
       _delay = delay;

  static const String host = 'lorcanajson.org';
  static const Map<String, String> _headers = {
    'User-Agent': HttpScryfallGateway.userAgent,
    'Accept': 'application/json',
  };

  final http.Client client;
  final LorcanaIndexStore store;
  final Clock _clock;
  final Delay _delay;

  final Map<CardLanguage, Future<List<LorcanaCard>>> _session = {};

  static Uri metadataUri(CardLanguage lang) =>
      Uri.https(host, '/files/current/${lang.code}/metadata.json');

  static Uri indexUri(CardLanguage lang) =>
      Uri.https(host, '/files/current/${lang.code}/allCards.json');

  @override
  String get sourceName => 'LorcanaJSON';

  @override
  String get sourceHost => host;

  @override
  List<CardLanguage> get languages => lorcanaLanguages;

  @override
  Future<List<LorcanaCard>> cards(CardLanguage lang) =>
      sessionMemo(_session, lang, () => _load(lang));

  Future<List<LorcanaCard>> _load(CardLanguage lang) async {
    final today = _clock();
    String? remote;
    SourceError? unreachable;
    try {
      remote = _generatedOn(await _get(metadataUri(lang)));
    } on SourceError catch (e) {
      unreachable = e;
    }
    final kept = await _decode(await store.read(lang.code), lang, today);
    if (kept != null && (unreachable != null || kept.generatedOn == remote)) {
      return kept.cards;
    }
    if (unreachable != null) throw unreachable;
    final String body;
    try {
      body = await _get(indexUri(lang));
    } on SourceError {
      // L'index gardé, même ancien, vaut mieux que rien.
      if (kept != null) return kept.cards;
      rethrow;
    }
    final fresh = await _decode(body, lang, today);
    if (fresh == null) {
      if (kept != null) return kept.cards;
      throw const SourceRejected(status: 200, details: 'réponse illisible');
    }
    try {
      await store.write(lang.code, body);
    } on Object {
      // Disque plein ou fermé : l'index sert pour la session.
    }
    return fresh.cards;
  }

  Future<String> _get(Uri uri) async => utf8.decode(
    await lorcanaGet(client, uri, headers: _headers, delay: _delay),
    allowMalformed: true,
  );

  static String? _generatedOn(String metadata) {
    try {
      final json = jsonDecode(metadata);
      return json is Map
          ? lorcanaJsonGeneratedOn(json.cast<String, Object?>())
          : null;
    } on FormatException {
      return null;
    }
  }

  /// `null` pour un fichier absent ou illisible.
  static Future<_Index?> _decode(
    String? body,
    CardLanguage lang,
    DateTime today,
  ) async {
    if (body == null) return null;
    return Isolate.run(() => _parse(body, lang, today));
  }

  static _Index? _parse(String body, CardLanguage lang, DateTime today) {
    try {
      final json = jsonDecode(body);
      if (json is! Map || json['cards'] is! List) return null;
      final index = json.cast<String, Object?>();
      return _Index(
        generatedOn: lorcanaJsonGeneratedOn(index),
        cards: lorcanaJsonCards(index, lang: lang, today: today),
      );
    } on FormatException {
      return null;
    }
  }
}

class _Index {
  const _Index({required this.generatedOn, required this.cards});

  final String? generatedOn;
  final List<LorcanaCard> cards;
}
