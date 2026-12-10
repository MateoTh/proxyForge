import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'gatherer_naming.dart';
import '../../domain/models/card_language.dart';
import '../../domain/ports/scan_source.dart';
import 'http_scryfall_gateway.dart' show HttpScryfallGateway;
import '../scryfall_throttle.dart';
import '../webp_header.dart';

/// Images Gatherer (FT-082) : la page de l'impression dans la langue, puis son
/// `og:image` (`gatherer-static.wizards.com/Cards/medium/…webp`, la plus
/// grande taille servie) et, pour une double face, son `cardBackImage`. Site non documenté : tout écart (404, pas de
/// balise, autre hôte, titre dans une autre langue, réseau) donne `null`.
///
/// Les réponses sont gardées pour la session, sauf les échecs réseau / 5xx.
class HttpGathererScans implements ScanSource {
  HttpGathererScans({
    required this.client,
    Clock clock = DateTime.now,
    Delay delay = realDelay,
  }) : _throttle = ScryfallThrottle(
         minInterval: const Duration(milliseconds: 200),
         clock: clock,
         delay: delay,
       );

  static const Duration timeout = Duration(seconds: 20);
  static const String imageHost = 'gatherer-static.wizards.com';

  /// En deçà, l'image Gatherer est plus pauvre que le PNG Scryfall
  /// (745×1040) : ZEN et le très ancien sont en 200×285.
  static const int minWidth = 500;

  final http.Client client;
  final ScryfallThrottle _throttle;
  final Map<String, Future<Scan?>> _memo = {};

  @override
  Future<Scan?> scan({
    required String set,
    required String number,
    required CardLanguage language,
    required String name,
    String? printedName,
    bool twoSided = false,
  }) {
    final locale = gathererLocale(language);
    if (locale == null) return Future.value();
    final page = gathererPage(
      set: set,
      number: number,
      locale: locale,
      name: name,
    );
    // Le titre d'une double face peut rester en anglais (MID 47) : contrôle
    // pour les cartes à une image seulement.
    final title = twoSided ? null : printedName;
    final key = '$page|$title|$twoSided';
    final known = _memo[key];
    if (known != null) return known;
    final request = _fetch(key, page, title, twoSided);
    _memo[key] = request;
    return request;
  }

  Future<Scan?> _fetch(
    String key,
    Uri page,
    String? printedName,
    bool twoSided,
  ) async {
    http.Response response;
    try {
      await _throttle.wait();
      response = await client
          .get(
            page,
            headers: const {
              'User-Agent': HttpScryfallGateway.userAgent,
              'Accept': 'text/html',
            },
          )
          .timeout(timeout);
    } on Object {
      _memo.remove(key);
      return null;
    }
    if (response.statusCode >= 500) {
      _memo.remove(key);
      return null;
    }
    if (response.statusCode != 200) return null;
    // UTF-8 quoi que dise l'en-tête : un repli latin-1 casserait les accents
    // du titre comparé au nom imprimé.
    final body = utf8.decode(response.bodyBytes, allowMalformed: true);
    final front = imageOf(body, printedName: printedName);
    if (front == null) return null;
    final back = twoSided ? backOf(body) : null;
    if (twoSided && (back == null || back == front)) return null;
    for (final image in [front, ?back]) {
      final size = await _sizeOf(image);
      if (size == null) {
        _memo.remove(key);
        return null;
      }
      final (width, _) = size;
      if (width < minWidth) return null;
    }
    return Scan(front: front, back: back);
  }

  /// Taille de l'image d'après ses 64 premiers octets ; `null` si la lecture
  /// échoue ou si l'en-tête est illisible (non gardé pour la session).
  Future<(int, int)?> _sizeOf(Uri image) async {
    try {
      await _throttle.wait();
      final response = await client
          .get(
            image,
            headers: const {
              'User-Agent': HttpScryfallGateway.userAgent,
              'Range': 'bytes=0-63',
            },
          )
          .timeout(timeout);
      if (response.statusCode != 200 && response.statusCode != 206) {
        return null;
      }
      return webpSize(response.bodyBytes);
    } on Object {
      return null;
    }
  }

  /// L'image de la page, si elle est sur [imageHost] et que le titre commence
  /// par [printedName] (une page sans traduction affiche le nom anglais et
  /// l'image anglaise).
  static Uri? imageOf(String html, {String? printedName}) {
    final image = _meta(html, 'og:image');
    if (image == null) return null;
    final url = Uri.tryParse(image);
    if (url == null || !url.isScheme('https') || url.host != imageHost) {
      return null;
    }
    if (printedName != null) {
      final title = _meta(html, 'og:title') ?? '';
      if (!_letters(title).startsWith(_letters(printedName))) return null;
    }
    return url;
  }

  /// Le verso de la page (`<img data-testid="cardBackImage" … src>`), s'il
  /// est sur [imageHost]. Une carte à une image (aventure) peut en porter un,
  /// égal au recto.
  static Uri? backOf(String html) {
    final tag = RegExp(r'<img[^>]*data-testid="cardBackImage"[^>]*>')
        .firstMatch(html)
        ?.group(0);
    if (tag == null) return null;
    final src = RegExp(r'\ssrc="([^"]+)"').firstMatch(tag)?.group(1);
    final url = src == null ? null : Uri.tryParse(_unescape(src));
    if (url == null || !url.isScheme('https') || url.host != imageHost) {
      return null;
    }
    return url;
  }

  static String? _meta(String html, String property) {
    final m = RegExp(
      '<meta[^>]+property="${RegExp.escape(property)}"[^>]+content="([^"]*)"',
    ).firstMatch(html);
    return m == null ? null : _unescape(m.group(1)!);
  }

  static String _unescape(String s) => s
      .replaceAll('&#x27;', "'")
      .replaceAll('&#39;', "'")
      .replaceAll('&quot;', '"')
      .replaceAll('&amp;', '&');

  static String _letters(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), '');
}
