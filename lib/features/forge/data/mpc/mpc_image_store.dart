import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

import '../../domain/bleed_extension.dart';
import '../../domain/models/cache_stats.dart';
import '../../domain/models/cached_image.dart';
import '../../domain/models/source_error.dart';
import '../../domain/mpc/mpc_art.dart';
import '../../domain/mpc/mpc_crop.dart';
import '../../domain/ports/cache_inspector.dart';
import '../../domain/ports/mpc_images.dart';
import '../scryfall_throttle.dart' show Clock, Delay, realDelay;
import 'serial_lane.dart';

/// Les images MPC Autofill, servies par Google Drive (FT-138), coupées au
/// format de la carte et gardées sur le disque par identifiant : l'image
/// pleine en `<id>.jpg`, les vignettes sous `vignettes/`.
///
/// - image pleine : une à la fois, une seconde au moins après la précédente,
///   pour toutes les forges ;
/// - vignettes : [maxThumbnails] à la fois au plus ;
/// - aucune relance automatique. Un 403 ou un 429 arrête les vignettes
///   jusqu'au prochain lancement ; à la forge, il arrête la forge.
class MpcImageStore implements MpcImages, CacheInspector {
  MpcImageStore({
    required this.directory,
    required this.client,
    required this.userAgent,
    Clock clock = DateTime.now,
    Delay delay = realDelay,
  }) : _lane = SerialLane(gap: gap, clock: clock, delay: delay);

  static const Duration gap = Duration(seconds: 1);

  /// Silence toléré : avant la réponse, puis entre deux morceaux.
  static const Duration timeout = Duration(seconds: 30);
  static const int maxThumbnails = 4;
  static const int quality = 95;

  static const _network = SourceNetworkError(attempts: 1, timeoutSeconds: 30);
  static const _unreadable = SourceRejected(status: 415, details: null);

  final Directory directory;
  final http.Client client;
  final String Function() userAgent;
  final SerialLane _lane;

  // --- Images pleines -----------------------------------------------------

  /// Change à chaque [abort] : une demande d'avant ne part plus.
  int _round = 0;
  Completer<void>? _abort;

  @override
  Future<CachedImage> fetch(MpcArt art) async {
    final file = File(p.join(directory.path, '${art.id}.jpg'));
    if (await _kept(file)) return CachedImage(path: file.path, fromCache: true);
    final round = _round;
    final bytes = await _lane.run(
      () async {
        final abort = _abort = Completer<void>();
        try {
          return await _download(art.imageUrl, abort);
        } finally {
          _abort = null;
        }
      },
      check: () {
        if (round != _round) throw _network;
      },
    );
    await _write(file, await _cut(bytes));
    return CachedImage(path: file.path, fromCache: false);
  }

  @override
  void abort() {
    _round++;
    final abort = _abort;
    if (abort != null && !abort.isCompleted) abort.complete();
  }

  // --- Vignettes ----------------------------------------------------------

  static final RegExp _size = RegExp(r'^w\d+-h\d+$');

  final Map<Uri, Future<Uint8List>> _loading = {};
  final Map<Uri, SourceError> _failed = {};
  final List<Completer<void>> _waiting = [];
  int _open = 0;
  SourceRejected? _refusal;

  /// Google refuse les vignettes : « Réessayer » n'a plus de sens.
  bool get thumbnailsRefused => _refusal != null;

  /// La vignette de [url], lue sur le disque ou demandée une fois. Un échec
  /// est retenu jusqu'à [retryThumbnail].
  Future<Uint8List> thumbnail(Uri url) =>
      _loading[url] ??= _thumbnail(url).whenComplete(() {
        _loading.remove(url);
      });

  /// « Réessayer » sous une vignette.
  void retryThumbnail(Uri url) => _failed.remove(url);

  Future<Uint8List> _thumbnail(Uri url) async {
    final id = url.queryParameters['id'];
    final size = url.queryParameters['sz'];
    if (url.host != MpcArt.host ||
        url.path != '/thumbnail' ||
        id == null ||
        !MpcArt.idPattern.hasMatch(id) ||
        size == null ||
        !_size.hasMatch(size)) {
      throw const SourceRejected(status: 400, details: null);
    }
    final file = File(p.join(_thumbnails.path, '$id-$size.jpg'));
    if (await _kept(file)) return file.readAsBytes();
    if (_failed[url] case final error?) throw error;
    await _enter();
    try {
      if (_refusal case final refusal?) throw refusal;
      final bytes = await _cut(await _download(url, Completer()));
      await _write(file, bytes);
      return bytes;
    } on SourceError catch (e) {
      if (e is SourceRejected && (e.status == 403 || e.status == 429)) {
        _refusal = e;
      }
      _failed[url] = e;
      rethrow;
    } finally {
      _leave();
    }
  }

  Future<void> _enter() async {
    if (_open < maxThumbnails) {
      _open++;
      return;
    }
    final turn = Completer<void>();
    _waiting.add(turn);
    // La place est transmise par [_leave] : [_open] ne change pas.
    await turn.future;
  }

  void _leave() {
    if (_waiting.isEmpty) {
      _open--;
    } else {
      _waiting.removeAt(0).complete();
    }
  }

  // --- Commun -------------------------------------------------------------

  Directory get _thumbnails => Directory(p.join(directory.path, 'vignettes'));

  static Future<bool> _kept(File file) async =>
      await file.exists() && await file.length() > 0;

  /// Les octets d'une image, ou un refus : Google répond aussi 200 avec une
  /// page HTML (quota, avertissement).
  Future<Uint8List> _download(Uri url, Completer<void> abort) async {
    final request = http.AbortableRequest(
      'GET',
      url,
      abortTrigger: abort.future,
    )..headers.addAll({'User-Agent': userAgent(), 'Accept': 'image/*'});
    final int status;
    final Uint8List bytes;
    try {
      final response = await client.send(request).timeout(timeout);
      status = response.statusCode;
      final body = BytesBuilder(copy: false);
      await for (final chunk in response.stream.timeout(timeout)) {
        body.add(chunk);
      }
      bytes = body.takeBytes();
    } on Exception {
      // Rien ne continue derrière un délai dépassé.
      if (!abort.isCompleted) abort.complete();
      throw _network;
    }
    if (status >= 400 && status < 500) {
      throw SourceRejected(status: status, details: null);
    }
    if (status != 200) throw _network;
    if (!_isPngOrJpeg(bytes)) throw _unreadable;
    return bytes;
  }

  static bool _isPngOrJpeg(Uint8List b) =>
      b.length > 3 &&
      ((b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) ||
          (b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47));

  static Future<Uint8List> _cut(Uint8List bytes) async {
    final out = await Isolate.run(() => cutMpcImage(bytes, quality: quality));
    if (out == null) throw _unreadable;
    return out;
  }

  static Future<void> _write(File file, Uint8List bytes) async {
    await file.parent.create(recursive: true);
    final part = File('${file.path}.part');
    try {
      await part.writeAsBytes(bytes, flush: true);
      await part.rename(file.path);
    } catch (_) {
      if (await part.exists()) await part.delete();
      rethrow;
    }
  }

  Stream<File> _files() async* {
    for (final dir in [directory, _thumbnails]) {
      if (!await dir.exists()) continue;
      await for (final e in dir.list(followLinks: false)) {
        if (e is File &&
            (e.path.endsWith('.jpg') || e.path.endsWith('.part'))) {
          yield e;
        }
      }
    }
  }

  @override
  Future<CacheStats?> stats() async {
    var bytes = 0;
    var count = 0;
    await for (final file in _files()) {
      if (!file.path.endsWith('.jpg')) continue;
      bytes += await file.length();
      count++;
    }
    return CacheStats(path: directory.path, bytes: bytes, imageCount: count);
  }

  @override
  Future<void> clear() async {
    for (final file in await _files().toList()) {
      await file.delete();
    }
    _failed.clear();
  }
}

/// [bytes] (PNG ou JPEG) coupés au format de la carte (FT-138, Q5), en JPEG ;
/// `null` si l'image est illisible. Pur, à lancer hors du fil de l'interface.
Uint8List? cutMpcImage(Uint8List bytes, {required int quality}) {
  final img.Image source;
  try {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return null;
    source = decoded;
  } on Object {
    return null;
  }
  final crop = MpcCrop.of(source.width, source.height);
  final isJpeg = bytes[0] == 0xFF;
  if (crop == null && isJpeg) return bytes;
  var card = crop == null
      ? source
      : img.copyCrop(
          source,
          x: crop.x,
          y: crop.y,
          width: crop.width,
          height: crop.height,
        );
  if (card.hasPalette || card.format != img.Format.uint8) {
    card = card.convert(format: img.Format.uint8, numChannels: 4);
  }
  if (card.numChannels == 4) {
    // Un JPEG n'a pas de transparence : les pixels non opaques prennent la
    // couleur du bord voisin, comme à l'impression (FT-131).
    final opaque = extendForBleed(
      RgbaPixels(
        card.getBytes(order: img.ChannelOrder.rgba),
        card.width,
        card.height,
      ),
      0,
      rgb: true,
    );
    card = img.Image.fromBytes(
      width: opaque.width,
      height: opaque.height,
      bytes: opaque.bytes.buffer,
      numChannels: 3,
    );
  }
  return Uint8List.fromList(img.encodeJpg(card, quality: quality));
}
