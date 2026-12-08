import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proxyforge/features/forge/data/scryfall_image_downloader.dart';
import 'package:proxyforge/features/forge/domain/models/scryfall_error.dart';

import '../../../support/ticker.dart';

final url = Uri.parse('https://cards.scryfall.io/png/front/f/f/ff1b.png?1');
final pngBytes = List<int>.generate(64, (i) => i);

/// EN-005 AC-4 : téléchargement d'image extrait de `DiskImageCache`, partagé
/// avec le cache web (mêmes reprises, mêmes rejets).
void main() {
  late Ticker ticker;
  setUp(() => ticker = Ticker(DateTime(2026, 12, 8, 12)));

  ScryfallImageDownloader downloader(
    http.Client client, {
    bool sendUserAgent = true,
  }) => ScryfallImageDownloader(
    client: client,
    clock: ticker.clock,
    delay: ticker.delay,
    sendUserAgent: sendUserAgent,
  );

  test('AC-4 - A transient Scryfall failure is retried', () async {
    var calls = 0;
    final d = downloader(
      MockClient((_) async {
        calls++;
        return calls == 1
            ? http.Response('busy', 503)
            : http.Response.bytes(pngBytes, 200);
      }),
    );

    expect(await d.download(url), pngBytes);
    expect(calls, 2);
  });

  test('AC-4 - Three transport failures give up cleanly', () async {
    var calls = 0;
    final d = downloader(
      MockClient((_) async {
        calls++;
        throw http.ClientException('down');
      }),
    );

    await expectLater(
      d.download(url),
      throwsA(const ScryfallNetworkError(attempts: 3, timeoutSeconds: 60)),
    );
    expect(calls, 3);
  });

  test(
    'AC-4 - Any transport exception is a network error, not a crash',
    () async {
      final d = downloader(MockClient((_) async => throw StateError('xhr')));
      await expectLater(d.download(url), throwsA(isA<ScryfallNetworkError>()));
    },
  );

  test('AC-4 - 404 is rejected without retry', () async {
    var calls = 0;
    final d = downloader(
      MockClient((_) async {
        calls++;
        return http.Response('nope', 404);
      }),
    );

    await expectLater(
      d.download(url),
      throwsA(const ScryfallRejected(status: 404, details: null)),
    );
    expect(calls, 1);
  });

  test('AC-6 - The web downloader sends Accept but no User-Agent', () async {
    final requests = <http.Request>[];
    final d = downloader(
      MockClient((r) async {
        requests.add(r);
        return http.Response.bytes(pngBytes, 200);
      }),
      sendUserAgent: false,
    );

    await d.download(url);

    expect(requests.single.headers.containsKey('User-Agent'), isFalse);
    expect(requests.single.headers['Accept'], 'image/png,*/*');
  });

  test('AC-4 - The native downloader keeps its User-Agent', () async {
    final requests = <http.Request>[];
    final d = downloader(
      MockClient((r) async {
        requests.add(r);
        return http.Response.bytes(pngBytes, 200);
      }),
    );

    await d.download(url);

    expect(requests.single.headers['User-Agent'], startsWith('proxyforge/'));
  });
}
