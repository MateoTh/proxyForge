import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/models/source_error.dart';
import '../scryfall_throttle.dart';
import 'yugioh_deck_parser.dart';
import 'yugioh_gateway.dart';
import 'yugipedia_wikitext.dart';

/// `yugipedia.com/api.php` (FT-118 AC-10), l'API MediaWiki du wiki, sans
/// clé ni compte : la source Yu-Gi-Oh! du web (YGOPRODeck n'y ouvre pas ses
/// images au navigateur, et interdit le chargement direct).
///
/// - Une carte est une page ; un titre est un passcode (sur huit chiffres)
///   ou un nom : les redirections du wiki couvrent les passcodes réels et
///   les noms français. 50 titres par appel.
/// - L'image est l'image d'origine de la page (`piprop=original`) : hors de
///   son site, Yugipedia ne crée pas de vignettes. Une page sans image, ou
///   dont l'image n'est pas un scan de carte, n'est pas une carte.
/// - Les autres artworks se lisent dans le wikitexte de la page, puis leurs
///   URL et tailles par `prop=imageinfo` : deux requêtes par carte.
///
/// Leurs règles : une requête par seconde au plus, s'identifier, garder les
/// réponses. Le débit ([throttle], 1 100 ms) est partagé avec les images.
/// Délai 30 s ; 3 tentatives sur réseau, 5xx ou délai ; un 4xx ou une erreur
/// de l'API est un refus, sans nouvelle tentative.
class HttpYugipediaGateway implements YugiohGateway, YugiohArtworkSource {
  HttpYugipediaGateway({
    required this.client,
    ScryfallThrottle? throttle,
    this.headers = browserHeaders,
  }) : _throttle = throttle ?? ScryfallThrottle(minInterval: interval);

  static const String host = 'yugipedia.com';
  static const String path = '/api.php';
  static const Duration interval = Duration(milliseconds: 1100);
  static const Duration timeout = Duration(seconds: 30);
  static const Duration retryPause = Duration(milliseconds: 500);
  static const int maxAttempts = 3;
  static const int titlesPerCall = 50;

  /// Dans un navigateur, `User-Agent` ne se règle pas : Yugipedia lit
  /// `Api-User-Agent` (accepté au contrôle CORS). Le nom de l'app et
  /// l'adresse du site publié.
  static const Map<String, String> browserHeaders = {
    'Api-User-Agent': 'proxyforge (https://mateoth.github.io/proxyForge/)',
    'Accept': 'application/json',
  };

  final http.Client client;
  final Map<String, String> headers;
  final ScryfallThrottle _throttle;

  @override
  Future<List<YugiohCard>> cardsByPasscode(List<String> passcodes) =>
      _pages([for (final p in passcodes) p.padLeft(8, '0')]);

  /// [french] : rien à demander de plus, les redirections ont déjà couvert
  /// les noms français.
  @override
  Future<List<YugiohCard>> cardsByName(
    List<String> names, {
    bool french = false,
  }) async => french ? const [] : _pages(names);

  Future<List<YugiohCard>> _pages(List<String> titles) async {
    final out = <YugiohCard>[];
    for (var i = 0; i < titles.length; i += titlesPerCall) {
      final chunk = titles.skip(i).take(titlesPerCall);
      final query = _query(
        await _get({
          'redirects': '1',
          'prop': 'pageimages',
          'piprop': 'original|name',
          'titles': chunk.join('|'),
        }),
      );
      // Titre de page → les questions qui y mènent (normalisations et
      // redirections, enchaînées).
      final asked = <String, Set<String>>{};
      for (final key in ['normalized', 'redirects']) {
        final steps = query[key];
        if (steps is! List) continue;
        for (final s in steps) {
          if (s is! Map) continue;
          final from = s['from'], to = s['to'];
          if (from is! String || to is! String) continue;
          asked.putIfAbsent(to, () => {})
            ..add(from)
            ..addAll(asked[from] ?? const {});
        }
      }
      final pages = query['pages'];
      if (pages is! List) continue;
      for (final page in pages) {
        final card = page is Map ? _card(page, asked) : null;
        if (card != null) out.add(card);
      }
    }
    return out;
  }

  static YugiohCard? _card(
    Map<Object?, Object?> page,
    Map<String, Set<String>> asked,
  ) {
    final title = page['title'];
    final id = page['pageid'];
    final original = page['original'];
    final file = page['pageimage'];
    if (title is! String || id is! num || original is! Map) return null;
    final source = original['source'];
    if (source is! String || file is! String || !isYugipediaScan(file)) {
      return null;
    }
    final queries = [...?asked[title], title];
    final image = Uri.parse(source);
    final width = original['width'];
    return YugiohCard(
      passcode: queries
          .where((q) => RegExp(r'^\d{4,9}$').hasMatch(q))
          .map(YugiohDeckParser.normalizePasscode)
          .firstWhere((_) => true, orElse: () => ''),
      name: title,
      type: '',
      artworks: [
        YugiohArtwork(
          set: YugiohDeckParser.artSet,
          passcode: '${id.toInt()}.0',
          image: image,
          thumbnail: image,
          width: width is num ? width.toInt() : null,
        ),
      ],
      queries: queries,
    );
  }

  @override
  Future<List<YugiohArtwork>> artworksOf(YugiohCard card) async {
    final page = card.artworks.first.passcode.split('.').first;
    final revisions = _query(
      await _get({
        'prop': 'revisions',
        'rvprop': 'content',
        'rvslots': 'main',
        'titles': card.name,
      }),
    )['pages'];
    final listed = yugipediaArtworks(_wikitext(revisions));
    if (listed.isEmpty) return const [];
    final query = _query(
      await _get({
        'prop': 'imageinfo',
        'iiprop': 'url|size|mime',
        'titles': listed
            .take(titlesPerCall)
            .map((a) => 'File:${a.file}')
            .join('|'),
      }),
    );
    // Un nom de fichier s'écrit avec des espaces ou des tirets bas.
    String norm(String file) => file.replaceAll('_', ' ');
    final renamed = <String, String>{};
    if (query['normalized'] case final List steps) {
      for (final s in steps) {
        if (s case {'from': final String from, 'to': final String to}) {
          renamed[from] = to;
        }
      }
    }
    final infos = <String, Map<Object?, Object?>>{};
    if (query['pages'] case final List pages) {
      for (final p in pages) {
        if (p case {
          'title': final String title,
          'imageinfo': [final Map<Object?, Object?> info, ...],
        }) {
          infos[norm(title)] = info;
        }
      }
    }
    return [
      for (final a in listed)
        if (infos[norm(renamed['File:${a.file}'] ?? 'File:${a.file}')]
            case {'url': final String url} && final info)
          YugiohArtwork(
            set: YugiohDeckParser.artSet,
            passcode: '$page.${a.number}',
            image: Uri.parse(url),
            thumbnail: Uri.parse(url),
            width: info['width'] is num ? (info['width'] as num).toInt() : null,
          ),
    ];
  }

  static String _wikitext(Object? pages) {
    if (pages case [
      {
        'revisions': [
          {'slots': {'main': {'content': final String content}}},
          ...,
        ],
      },
      ...,
    ]) {
      return content;
    }
    return '';
  }

  static Map<Object?, Object?> _query(Object? json) =>
      json is Map && json['query'] is Map ? json['query'] as Map : const {};

  /// `action=query` en JSON, CORS ouvert (`origin=*`).
  Future<Object?> _get(Map<String, String> parameters) async {
    final query = {
      'action': 'query',
      'format': 'json',
      'formatversion': '2',
      'origin': '*',
      ...parameters,
    };
    final uri = Uri(
      scheme: 'https',
      host: host,
      path: path,
      query: query.entries
          .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
          .join('&'),
    );
    final response = await _send(uri);
    Object? json;
    try {
      json = jsonDecode(utf8.decode(response.bodyBytes, allowMalformed: true));
    } on FormatException {
      json = null;
    }
    final error = json is Map ? json['error'] : null;
    final status = response.statusCode;
    if (status >= 400 || error != null) {
      throw SourceRejected(
        status: status,
        details: error is Map && error['code'] is String
            ? error['code'] as String
            : null,
      );
    }
    return json;
  }

  Future<http.Response> _send(Uri uri) async {
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      await _throttle.wait();
      http.Response response;
      try {
        response = await client.get(uri, headers: headers).timeout(timeout);
      } on Object {
        if (attempt == maxAttempts) throw _networkError();
        await _throttle.pause(retryPause);
        continue;
      }
      if (response.statusCode >= 500) {
        if (attempt == maxAttempts) throw _networkError();
        await _throttle.pause(retryPause);
        continue;
      }
      return response;
    }
    throw _networkError();
  }

  static SourceNetworkError _networkError() => SourceNetworkError(
    attempts: maxAttempts,
    timeoutSeconds: timeout.inSeconds,
  );
}
