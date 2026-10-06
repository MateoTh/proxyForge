import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../forge/data/http_scryfall_gateway.dart';
import '../../forge/domain/models/scryfall_error.dart';
import '../domain/ports/art_fetcher.dart';

/// `art_crop` depuis cards.scryfall.io (CDN, sans cadence imposée) : même
/// User-Agent que l'API, timeout 30 s, pas de cache disque (une illustration
/// par ticket).
class HttpArtFetcher implements ArtFetcher {
  const HttpArtFetcher({required this.client});

  final http.Client client;

  @override
  Future<Uint8List> fetch(Uri url) async {
    http.Response response;
    try {
      response = await client
          .get(
            url,
            headers: const {'User-Agent': HttpScryfallGateway.userAgent},
          )
          .timeout(HttpScryfallGateway.timeout);
    } on TimeoutException {
      throw _network;
    } on SocketException {
      throw _network;
    } on http.ClientException {
      throw _network;
    }
    if (response.statusCode >= 500) throw _network;
    if (response.statusCode >= 400) {
      throw ScryfallRejected(status: response.statusCode, details: null);
    }
    return response.bodyBytes;
  }

  static final ScryfallNetworkError _network = ScryfallNetworkError(
    attempts: 1,
    timeoutSeconds: HttpScryfallGateway.timeout.inSeconds,
  );
}
