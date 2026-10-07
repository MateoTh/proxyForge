import 'dart:async';
import 'dart:typed_data';

import 'package:proxyforge/features/forge/domain/models/scryfall_error.dart';
import 'package:proxyforge/features/token_print/domain/models/mono_bitmap.dart';
import 'package:proxyforge/features/token_print/domain/models/token_art.dart';
import 'package:proxyforge/features/token_print/domain/models/token_print_prefs.dart';
import 'package:proxyforge/features/token_print/domain/ports/art_fetcher.dart';
import 'package:proxyforge/features/token_print/domain/ports/ticket_composer.dart';
import 'package:proxyforge/features/token_print/domain/ports/token_print_prefs_store.dart';
import 'package:proxyforge/features/token_print/domain/ports/token_search_gateway.dart';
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
  Future<List<Map<String, Object?>>> searchTokens(String name) {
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

  TokenPrintCubit build() => TokenPrintCubit(
    prefsStore: prefsStore,
    tokenSearch: TokenSearch(gateway),
    fetcher: fetcher,
    composer: composer,
  );
}
