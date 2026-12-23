import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/forge/data/deck_archive_codec.dart';
import 'package:proxyforge/features/forge/data/file_design_store.dart';
import 'package:proxyforge/features/forge/data/web/virtual_files.dart';
import 'package:proxyforge/features/forge/data/web/web_design_store.dart';
import 'package:proxyforge/features/forge/domain/deck_archive/deck_import.dart';
import 'package:proxyforge/features/forge/domain/design_library.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/ports/design_store.dart';

import '../../support/web_fakes.dart';

const games = {
  GameId.magic,
  GameId.pokemon,
  GameId.lorcana,
  GameId.yugioh,
  GameId.riftbound,
};

/// Une decklist par jeu : carte simple, double face (recto + verso perso),
/// jeton à design perso au dos d'une paire (FT-113).
const decklists = {
  GameId.magic:
      '1 Sol Ring (C17) 223 [perso: Sol Ring doré]\n'
      '1 Lightning Bolt (2ED) 162\n'
      '1 Invasion of Tolvada (MOM) 241 [perso: Tolvada nuit]\n'
      '\n// Jetons\n'
      '2 Soldier (TMOM) 2 // Zombie (TMOM) 5 [perso: Jeton bleu]\n',
  GameId.pokemon:
      '3 Charizard ex OBF 125 [perso: Sol Ring doré]\n'
      '4 Arven SVI 166 [perso: Tolvada nuit]\n'
      '1 Rare Candy SVI 191 [perso: Jeton bleu]\n',
  GameId.lorcana:
      '4 Elsa - Spirit of Winter [perso: Sol Ring doré]\n'
      '2 Mickey Mouse - Brave Little Tailor [perso: Tolvada nuit]\n'
      '1 Hades - King of Olympus [perso: Jeton bleu]\n',
  GameId.yugioh:
      '3 Dark Magician [perso: Sol Ring doré]\n'
      '1 Blue-Eyes White Dragon [perso: Tolvada nuit]\n'
      '1 Pot of Greed [perso: Jeton bleu]\n',
  GameId.riftbound:
      '3 Jinx - Loose Cannon [perso: Sol Ring doré]\n'
      '1 Ahri - Alluring [perso: Tolvada nuit]\n'
      '1 Teemo - Scout [perso: Jeton bleu]\n',
};

Uint8List photo(int seed, {int w = 400, int h = 500}) {
  final image = img.Image(width: w, height: h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      image.setPixelRgb(
        x,
        y,
        (x * seed) % 256,
        (y + seed) % 256,
        (x ^ y) % 256,
      );
    }
  }
  return img.encodePng(image);
}

const rect = CropRect(left: 50, top: 50, width: 252, height: 352);

bool samePixels(Uint8List a, Uint8List b) {
  final x = img.decodeImage(a)!;
  final y = img.decodeImage(b)!;
  if (x.width != y.width || x.height != y.height) return false;
  for (var j = 0; j < x.height; j++) {
    for (var i = 0; i < x.width; i++) {
      if (x.getPixel(i, j) != y.getPixel(i, j)) return false;
    }
  }
  return true;
}

/// Mes designs du client, sur le web, pour [game].
Future<WebDesignStore> clientStore(GameId game) async {
  final files = await VirtualFiles.open(MemoryBlobs());
  final store = WebDesignStore(files);
  for (final (i, name) in [
    'Sol Ring doré',
    'Tolvada nuit',
    'Jeton bleu',
  ].indexed) {
    final front = '/support/picked/$i-front.png';
    await files.write(front, photo(i + 1));
    String? back;
    if (name == 'Tolvada nuit') {
      back = '/support/picked/$i-back.png';
      await files.write(back, photo(i + 7));
    }
    await store.add(
      name: name,
      identity: '${game.name}-card-$i',
      cardName: 'Card $i',
      game: game,
      front: DesignSource(path: front, rect: rect),
      back: back == null ? null : DesignSource(path: back, rect: rect),
    );
  }
  return store;
}

/// FT-121 AC-2 / AC-3 : un deck avec designs perso exporté depuis le web et
/// importé dans le desktop donne la même decklist et les mêmes images.
void main() {
  late Directory root;
  setUp(() => root = Directory.systemTemp.createTempSync('roundtrip'));
  tearDown(() => root.deleteSync(recursive: true));

  for (final game in games) {
    test('AC-2 / AC-3 - web to desktop, ${game.name}', () async {
      final web = await clientStore(game);
      final webLibrary = DesignLibrary(await web.load());
      final decklist = decklists[game]!;

      final zip = encodeDeckArchive(
        await collectDeckArchive(
          decklist: decklist,
          game: game,
          library: webLibrary,
          store: web,
          app: '0.1.5',
          createdAt: DateTime.utc(2026, 12, 11),
        ),
      );

      final desktop = FileDesignStore(Directory(p.join(root.path, game.name)));
      final desktopLibrary = DesignLibrary(await desktop.load());
      final plan = await planDeckImport(
        decodeDeckArchive(zip, games: games),
        desktopLibrary,
        desktop,
      );
      expect(plan.conflicts, isEmpty);
      final result = await applyDeckImport(
        plan,
        const {},
        desktopLibrary,
        desktop,
      );

      expect(result.game, game);
      expect(result.decklist, decklist);
      final imported = DesignLibrary(await desktop.load());
      expect(imported.designs, hasLength(3));
      for (final mine in webLibrary.designs) {
        final theirs = imported.byName(mine.name)!;
        expect(theirs.identity, mine.identity);
        expect(theirs.cardName, mine.cardName);
        expect(theirs.game, game);
        expect(theirs.size, mine.size);
        expect(
          samePixels(
            File(theirs.frontPath).readAsBytesSync(),
            await web.readImage(mine.frontPath),
          ),
          isTrue,
          reason: '${mine.name} recto',
        );
        expect(theirs.backPath == null, mine.backPath == null);
        if (mine.backPath case final back?) {
          expect(
            samePixels(
              File(theirs.backPath!).readAsBytesSync(),
              await web.readImage(back),
            ),
            isTrue,
            reason: '${mine.name} verso',
          );
        }
      }
    });
  }

  test('AC-6 - importing my own export again reuses every design', () async {
    final web = await clientStore(GameId.magic);
    final library = DesignLibrary(await web.load());
    final zip = encodeDeckArchive(
      await collectDeckArchive(
        decklist: decklists[GameId.magic]!,
        game: GameId.magic,
        library: library,
        store: web,
      ),
    );
    final plan = await planDeckImport(
      decodeDeckArchive(zip, games: games),
      library,
      web,
    );
    expect([
      for (final i in plan.items) i.action,
    ], everyElement(DesignImportAction.reuse));
    final result = await applyDeckImport(plan, const {}, library, web);
    expect(result.reused, 3);
    expect(await web.load(), library.designs);
  });

  /// FT-138 AC-22 : l'art MPC voyage dans la decklist, jamais en image.
  test('FT-138 AC-22 - MPC arts travel in the decklist alone', () async {
    const decklist =
        '1 Sol Ring (C17) 223 [perso: Sol Ring doré]\n'
        '3 Lightning Bolt (2ED) 162 [fr] '
        '[mpc: 1_2fndpXTmICPjtddZOwsP80uls9CQ87D MrTeferi]\n'
        '1 Lightning Bolt (2ED) 162\n'
        '1 Delver of Secrets (ISD) 51 [mpc: abc Dom] [mpc-verso: def Eve]\n'
        '\n// Jetons\n'
        '2 Soldier (TMOM) 2 [mpc: ghi Dom] // Zombie (TMOM) 5\n';
    final web = await clientStore(GameId.magic);
    final deck = await collectDeckArchive(
      decklist: decklist,
      game: GameId.magic,
      library: DesignLibrary(await web.load()),
      store: web,
    );
    final zip = encodeDeckArchive(deck);
    final files = [for (final f in ZipDecoder().decodeBytes(zip)) f.name];
    expect(files.where((f) => f.endsWith('.png')), hasLength(1));
    expect(files.join(' '), isNot(contains('mpc')));

    final read = decodeDeckArchive(zip, games: games);
    expect(read.designs, hasLength(1));
    final desktop = FileDesignStore(Directory(p.join(root.path, 'mpc')));
    final library = DesignLibrary(await desktop.load());
    final plan = await planDeckImport(read, library, desktop);
    final result = await applyDeckImport(plan, const {}, library, desktop);
    expect(result.decklist, decklist);
    expect((await desktop.load()).single.name, 'Sol Ring doré');
  });
}
