import 'dart:async';
import 'dart:typed_data';

import 'package:proxyforge/features/forge/domain/models/scryfall_error.dart';
import 'package:proxyforge/features/token_print/domain/models/mono_bitmap.dart';
import 'package:proxyforge/features/token_print/domain/models/token_art.dart';
import 'package:proxyforge/features/token_print/domain/models/token_print_prefs.dart';
import 'package:proxyforge/features/token_print/domain/models/print_event.dart';
import 'package:proxyforge/features/token_print/domain/ports/art_fetcher.dart';
import 'package:proxyforge/features/token_print/domain/ports/bluetooth_access.dart';
import 'package:proxyforge/features/token_print/domain/ports/printer_link.dart';
import 'package:proxyforge/features/token_print/domain/ports/ticket_composer.dart';
import 'package:proxyforge/features/token_print/domain/ports/token_print_prefs_store.dart';
import 'package:proxyforge/features/token_print/domain/ports/token_search_gateway.dart';
import 'package:proxyforge/features/token_print/domain/thermal_print_job.dart';
import 'package:proxyforge/features/token_print/domain/token_search.dart';
import 'package:proxyforge/features/token_print/presentation/cubit/token_print_cubit.dart';

import 'fixtures.dart';
import 'images.dart';

class FakePrefsStore implements TokenPrintPrefsStore {
  FakePrefsStore([this.prefs = const TokenPrintPrefs()]);

  TokenPrintPrefs prefs;

  @override
  Future<TokenPrintPrefs> load() async => prefs;

  @override
  Future<void> save(TokenPrintPrefs value) async => prefs = value;
}

/// Recherche : réponses par requête (fixtures `tokens/`), erreur ou attente
/// contrôlée.
class FakeTokenGateway implements TokenSearchGateway {
  final answers = <String, List<Map<String, Object?>>>{};
  final pending = <String, Completer<List<Map<String, Object?>>>>{};
  Object? error;
  final queries = <String>[];

  @override
  Future<List<Map<String, Object?>>> searchTokens(
    String name, {
    List<String>? words,
  }) {
    queries.add(name);
    final e = error;
    if (e != null) return Future.error(e);
    final wait = pending[name];
    if (wait != null) return wait.future;
    return Future.value(answers[name] ?? const []);
  }
}

class FakeArtFetcher implements ArtFetcher {
  Object? error;
  final fetched = <Uri>[];

  @override
  Future<Uint8List> fetch(Uri url) async {
    fetched.add(url);
    final e = error;
    if (e != null) throw e;
    return Uint8List.fromList([1, 2, 3]);
  }
}

/// Ticket factice 384 × 536 ; le PNG est une image valide (1 × 1) ; [pngInputs]
/// garde les bitmaps encodés (hauteur de la bande).
class FakeTicketComposer implements TicketComposer {
  Object? error;
  final pngInputs = <MonoBitmap>[];
  final composed = <TokenArt>[];

  @override
  Future<MonoBitmap> compose(TokenArt art, Uint8List artBytes) async {
    composed.add(art);
    final e = error;
    if (e != null) throw e;
    return MonoBitmap(384, 536);
  }

  @override
  Future<Uint8List> png(MonoBitmap bitmap) async {
    pngInputs.add(bitmap);
    return kTransparentImage;
  }
}

List<Map<String, Object?>> tokenFixture(String name) => [
  for (final c in scryfallFixture('tokens/$name')['data']! as List)
    (c as Map).cast<String, Object?>(),
];

const scryfallDown = ScryfallNetworkError(attempts: 3, timeoutSeconds: 30);

/// Accès Bluetooth : disponibilité choisie par le test, changements poussés.
class FakeBluetoothAccess implements BluetoothAccess {
  BluetoothAvailability availability = BluetoothAvailability.ready;
  final changesController = StreamController<BluetoothAvailability>.broadcast();
  var settingsOpened = 0;
  var requests = 0;

  @override
  Future<BluetoothAvailability> request() async {
    requests++;
    return availability;
  }

  @override
  Stream<BluetoothAvailability> get changes => changesController.stream;

  @override
  Future<void> openSettings() async => settingsOpened++;
}

/// Connexion : enregistre les octets ; [failAfter] lève
/// `PrinterFailure(disconnected)` au premier paquet qui dépasse ce total.
class FakePrinterConnection implements PrinterConnection {
  FakePrinterConnection({this.maxChunk = 4096, this.failAfter});

  @override
  final int maxChunk;
  int? failAfter;

  final written = <int>[];
  final notify = StreamController<List<int>>.broadcast();
  final lost = Completer<void>();
  var closed = false;

  @override
  Stream<List<int>> get notifications => notify.stream;

  @override
  Future<void> get disconnected => lost.future;

  /// Retient chaque écriture jusqu'à sa complétion (tests de widgets : le
  /// temps simulé viderait sinon tout l'envoi en une image).
  Completer<void>? gate;

  @override
  Future<void> write(List<int> chunk) async {
    final g = gate;
    if (g != null) await g.future;
    final limit = failAfter;
    if (limit != null && written.length + chunk.length > limit) {
      if (!lost.isCompleted) lost.complete();
      throw const PrinterFailure(PrinterFailureReason.disconnected);
    }
    written.addAll(chunk);
  }

  @override
  Future<void> close() async {
    closed = true;
    if (!lost.isCompleted) lost.complete();
  }
}

/// Lien BLE : appareils annoncés au scan (puis fin), connexions servies
/// dans l'ordre de [connections], ou échec [connectError].
class FakePrinterLink implements PrinterLink {
  List<PrinterDevice> devices = const [
    PrinterDevice(id: 'aa', name: 'GB03', serviceUuids: ['ae30'], rssi: -58),
    PrinterDevice(id: 'bb', name: 'MXW01', rssi: -70),
    PrinterDevice(id: 'cc', name: 'JBL Flip 5', rssi: -85),
  ];
  StreamController<List<PrinterDevice>>? scanController;
  var holdScan = false;
  Object? connectError;
  final connections = <FakePrinterConnection>[];
  final connected = <PrinterDevice>[];
  var scans = 0;
  var stops = 0;

  FakePrinterConnection get last => connections.last;

  @override
  Stream<List<PrinterDevice>> scan({
    Duration timeout = const Duration(seconds: 8),
  }) {
    scans++;
    final c = StreamController<List<PrinterDevice>>();
    scanController = c;
    if (!holdScan) {
      scheduleMicrotask(() {
        if (devices.isNotEmpty) c.add(devices);
        c.close();
      });
    }
    return c.stream;
  }

  @override
  Future<void> stopScan() async => stops++;

  @override
  Future<PrinterConnection> connect(PrinterDevice device) async {
    connected.add(device);
    final e = connectError;
    if (e != null) throw e;
    final c = FakePrinterConnection();
    connections.add(c);
    return c;
  }
}

class TokenPrintHarness {
  TokenPrintHarness({TokenPrintPrefs prefs = const TokenPrintPrefs()})
    : prefsStore = FakePrefsStore(prefs) {
    gateway.answers['goblin'] = tokenFixture('search_goblin');
    gateway.answers['treasure'] = tokenFixture('search_treasure');
  }

  final FakePrefsStore prefsStore;
  final gateway = FakeTokenGateway();
  final fetcher = FakeArtFetcher();
  final composer = FakeTicketComposer();

  /// Pause au-delà de laquelle l'imprimante est « bloquée » (réduit).
  static const pauseTimeout = Duration(milliseconds: 300);

  final access = FakeBluetoothAccess();
  final link = FakePrinterLink();

  TokenPrintCubit build() => TokenPrintCubit(
    prefsStore: prefsStore,
    tokenSearch: TokenSearch(gateway),
    fetcher: fetcher,
    composer: composer,
    access: access,
    link: link,
    job: const ThermalPrintJob(
      chunkDelay: Duration.zero,
      pauseTimeout: pauseTimeout,
    ),
  );
}
