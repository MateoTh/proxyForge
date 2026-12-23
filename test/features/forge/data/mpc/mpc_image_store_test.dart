import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/forge/data/mpc/mpc_image_store.dart';
import 'package:proxyforge/features/forge/domain/models/source_error.dart';
import 'package:proxyforge/features/forge/domain/mpc/mpc_art.dart';

import '../../../../support/ticker.dart';

/// Une image synthétique : un cadre rouge de [border] px, du gris dedans.
img.Image _framed(int w, int h, int border, {int channels = 3}) {
  final i = img.Image(width: w, height: h, numChannels: channels)
    ..clear(img.ColorRgb8(200, 0, 0));
  return img.fillRect(
    i,
    x1: border,
    y1: border,
    x2: w - border - 1,
    y2: h - border - 1,
    color: img.ColorRgba8(90, 90, 90, 255),
  );
}

final List<int> _withBleed = img.encodePng(_framed(294, 400, 13));
final List<int> _bare = img.encodePng(_framed(250, 349, 0));

const _a = MpcArt(id: 'aaa', creator: 'Dom');
const _b = MpcArt(id: 'bbb', creator: 'Nyx');

/// FT-138 AC-9, AC-12, AC-13, AC-14 : les images de Google.
void main() {
  late Directory dir;
  late Ticker ticker;
  late List<Uri> requests;
  late int open;
  late int maxOpen;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('proxyforge_mpcimg_');
    ticker = Ticker(DateTime(2026, 12, 22, 12));
    requests = [];
    open = 0;
    maxOpen = 0;
  });
  tearDown(() => dir.deleteSync(recursive: true));

  MpcImageStore store([Future<http.Response> Function(http.Request)? answer]) =>
      MpcImageStore(
        directory: Directory(p.join(dir.path, 'mpc')),
        client: MockClient((r) async {
          requests.add(r.url);
          open++;
          if (open > maxOpen) maxOpen = open;
          try {
            return answer == null
                ? http.Response.bytes(_withBleed, 200)
                : await answer(r);
          } finally {
            open--;
          }
        }),
        clock: ticker.clock,
        delay: ticker.delay,
      );

  img.Image read(String path) => img.decodeImage(File(path).readAsBytesSync())!;

  test('AC-12: the bleed is cut, the card fills the kept image', () async {
    final kept = await store().fetch(_a);
    expect(requests, [
      Uri.parse('https://drive.google.com/uc?id=aaa&export=download'),
    ]);
    expect(kept.fromCache, isFalse);
    expect(p.basename(kept.path), 'aaa.jpg');
    final image = read(kept.path);
    expect((image.width, image.height), (268, 374));
    expect(image.getPixel(2, 2).r, closeTo(90, 12), reason: 'no red frame');
    expect(image.getPixel(265, 371).r, closeTo(90, 12));
  });

  test('AC-12: a bare card is kept whole', () async {
    final kept = await store((_) async => http.Response.bytes(_bare, 200))
        .fetch(_a);
    final image = read(kept.path);
    expect((image.width, image.height), (250, 349));
  });

  test(
    'AC-13: a kept image is never asked again, even after a restart',
    () async {
      await store().fetch(_a);
      final again = await store().fetch(_a);
      expect(again.fromCache, isTrue);
      expect(requests, hasLength(1));
    },
  );

  test('AC-9: neither an image nor a thumbnail names the app', () async {
    final headers = <Map<String, String>>[];
    final s = store((r) async {
      headers.add(r.headers);
      return http.Response.bytes(_withBleed, 200);
    });
    await s.fetch(_a);
    await s.thumbnail(_a.thumbnailUrl);
    expect(headers, hasLength(2));
    for (final h in headers) {
      expect(h.containsKey('User-Agent'), isFalse);
      expect(h.toString().toLowerCase(), isNot(contains('proxyf')));
    }
  });

  test('AC-9: full images go one by one, a second after each', () async {
    final s = store();
    await Future.wait([s.fetch(_a), s.fetch(_b)]);
    expect(maxOpen, 1);
    expect(ticker.delays, [const Duration(seconds: 1)]);
  });

  for (final (label, answer) in <(String, http.Response)>[
    ('403', http.Response('', 403)),
    ('429', http.Response('', 429)),
    ('404', http.Response('', 404)),
    ('quota page', http.Response('<!DOCTYPE html><title>Quota</title>', 200)),
    ('truncated image', http.Response.bytes(_withBleed.sublist(0, 40), 200)),
  ]) {
    test('AC-13: $label is a refusal, asked once, nothing written', () async {
      final s = store((_) async => answer);
      await expectLater(s.fetch(_a), throwsA(isA<SourceRejected>()));
      expect(requests, hasLength(1));
      final files = Directory(p.join(dir.path, 'mpc'));
      expect(
        files.existsSync() ? files.listSync(recursive: true) : const [],
        isEmpty,
      );
    });
  }

  test('AC-13: a network failure is not retried', () async {
    final s = store((_) => Future.error(const SocketException('coupé')));
    await expectLater(s.fetch(_a), throwsA(isA<SourceNetworkError>()));
    expect(requests, hasLength(1));
  });

  test('AC-13: aborting cuts the download before the next one', () async {
    final log = <String>[];
    final s = MpcImageStore(
      directory: Directory(p.join(dir.path, 'mpc')),
      client: _AbortableClient(log),
      clock: ticker.clock,
      delay: ticker.delay,
    );
    final first = expectLater(s.fetch(_a), throwsA(isA<SourceError>()));
    final queued = expectLater(s.fetch(_b), throwsA(isA<SourceError>()));
    await pumpEventQueue();
    s.abort();
    await first;
    await queued;
    final next = await s.fetch(const MpcArt(id: 'ccc', creator: 'X'));
    expect(next.path, endsWith('ccc.jpg'));
    expect(log, ['open aaa', 'cut aaa', 'open ccc', 'done ccc']);
  });

  group('thumbnails', () {
    Uri thumb(String id) => MpcArt(id: id, creator: 'X').thumbnailUrl;

    test('AC-12: a thumbnail is cut, then kept', () async {
      final s = store();
      final bytes = await s.thumbnail(thumb('aaa'));
      final image = img.decodeImage(bytes)!;
      expect((image.width, image.height), (268, 374));
      await store().thumbnail(thumb('aaa'));
      expect(requests, [thumb('aaa')]);
    });

    test('the two sizes are two files', () async {
      final s = store();
      await s.thumbnail(_a.thumbnailUrl);
      await s.thumbnail(_a.largeUrl);
      expect(requests, [_a.thumbnailUrl, _a.largeUrl]);
    });

    test('AC-9: at most four at a time', () async {
      final gates = <Completer<void>>[];
      final s = store((_) async {
        final g = Completer<void>();
        gates.add(g);
        await g.future;
        return http.Response.bytes(_withBleed, 200);
      });
      final all = [for (var i = 0; i < 10; i++) s.thumbnail(thumb('t$i'))];
      await pumpEventQueue();
      expect(requests, hasLength(4));
      while (requests.length < 10 || gates.any((g) => !g.isCompleted)) {
        for (final g in gates.where((g) => !g.isCompleted).toList()) {
          g.complete();
        }
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      await Future.wait(all);
      expect(maxOpen, 4);
      expect(requests, hasLength(10));
    });

    test('AC-9: a 429 stops every later thumbnail, not the forge', () async {
      var refuse = true;
      final s = store(
        (_) async => refuse
            ? http.Response('', 429)
            : http.Response.bytes(_withBleed, 200),
      );
      await expectLater(
        s.thumbnail(thumb('aaa')),
        throwsA(isA<SourceRejected>()),
      );
      expect(s.thumbnailsRefused, isTrue);
      refuse = false;
      await expectLater(
        s.thumbnail(thumb('bbb')),
        throwsA(isA<SourceRejected>()),
      );
      expect(requests, hasLength(1));
      await s.fetch(_a);
      expect(requests, hasLength(2));
    });

    test('AC-8: a failed thumbnail is asked again only on demand', () async {
      var fail = true;
      final s = store(
        (_) async => fail
            ? http.Response('', 500)
            : http.Response.bytes(_withBleed, 200),
      );
      final url = thumb('aaa');
      await expectLater(s.thumbnail(url), throwsA(isA<SourceError>()));
      fail = false;
      await expectLater(s.thumbnail(url), throwsA(isA<SourceError>()));
      expect(requests, hasLength(1));
      s.retryThumbnail(url);
      expect(await s.thumbnail(url), isNotEmpty);
      expect(requests, hasLength(2));
    });

    test('another Google URL is never requested', () async {
      final s = store();
      for (final bad in [
        'https://drive.google.com/file/d/abc',
        'https://drive.google.com/thumbnail?sz=w400-h400&id=../x',
        'https://drive.google.com/thumbnail?sz=../../x&id=abc',
      ]) {
        await expectLater(
          s.thumbnail(Uri.parse(bad)),
          throwsA(isA<SourceRejected>()),
        );
      }
      expect(requests, isEmpty);
    });
  });

  test('AC-14: images and thumbnails are counted, then removed', () async {
    final s = store();
    await s.fetch(_a);
    await s.fetch(_b);
    for (final id in ['x', 'y', 'z']) {
      await s.thumbnail(MpcArt(id: id, creator: 'X').thumbnailUrl);
    }
    final stats = (await s.stats())!;
    expect(stats.imageCount, 5);
    expect(stats.bytes, greaterThan(0));
    await s.clear();
    expect((await s.stats())!.imageCount, 0);
    expect((await s.stats())!.bytes, 0);
  });
}

/// Un client dont la première réponse ne vient jamais : seule l'annulation
/// la termine.
class _AbortableClient extends http.BaseClient {
  _AbortableClient(this.log);

  final List<String> log;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final id = request.url.queryParameters['id']!;
    log.add('open $id');
    if (id != 'ccc') {
      await (request as http.Abortable).abortTrigger!;
      log.add('cut $id');
      throw http.RequestAbortedException(request.url);
    }
    log.add('done $id');
    return http.StreamedResponse(Stream.value(_withBleed), 200);
  }
}
