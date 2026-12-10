import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/data/web/web_pickers.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_deck_parser.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_game.dart';
import 'package:proxyforge/features/forge/domain/game/game_catalog.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/ports/pickers.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/yugioh_fixtures.dart';

/// FT-118 AC-1 et AC-2 : le Cubit convertit un `.ydk` chaque fois que le jeu
/// lit le texte, et les sélecteurs acceptent `.ydk`.
void main() {
  const parser = YugiohDeckParser();
  final ydk = File('test/fixtures/yugioh/ycs_santiago_748906.ydk')
      .readAsStringSync();
  final ydke = File('test/fixtures/yugioh/ycs_santiago_748906.ydke.txt')
      .readAsStringSync();
  final converted = parser.normalize(ydk);

  late ForgeHarness h;

  setUp(() => h = ForgeHarness());

  Future<ForgeCubit> cubit({bool yugioh = true}) async {
    final c = h.build(
      games: GameCatalog({
        GameId.magic: () => h.magic,
        GameId.yugioh: () => yugiohGame(gateway: FixtureYgoprodeck()),
      }),
    );
    addTearDown(c.close);
    await c.start();
    if (yugioh) c.selectGame(GameId.yugioh);
    return c;
  }

  group('FT-118 AC-1 the field shows the converted text', () {
    test('a pasted .ydk', () async {
      final c = await cubit();
      c.pasteText(ydk);
      expect(c.state.input.text, converted);
      expect(c.state.input.text, startsWith('Main Deck\n3 13597785\n'));
      expect(c.state.input, isA<PastedDecklist>());
    });

    test('a pasted ydke:// link gives the same text', () async {
      final c = await cubit();
      c.pasteText(ydke);
      expect(c.state.input.text, converted);
    });

    test('a chosen or dropped .ydk file, BOM removed', () async {
      final c = await cubit();
      c.loadFile(name: 'elfnote.ydk', text: '﻿$ydk');
      expect(c.state.input.text, converted);
      expect(c.state.input.baseName, 'elfnote');
      when(
        h.decklistPicker.pick,
      ).thenAnswer((_) async => PickedDecklist(name: 'autre.ydk', text: ydk));
      await c.pickFile();
      expect(c.state.input.text, converted);
      expect(c.state.input.baseName, 'autre');
    });

    test('typed text that is not a .ydk is left alone', () async {
      final c = await cubit();
      c.pasteText('3 Ash Blossom & Joyous Spring\n');
      expect(c.state.input.text, '3 Ash Blossom & Joyous Spring\n');
    });

    test('in another game the .ydk stays raw, then follows the game', () async {
      final c = await cubit(yugioh: false);
      c.loadFile(name: 'elfnote.ydk', text: ydk);
      expect(c.state.input.text, ydk);
      c.selectGame(GameId.yugioh);
      expect(c.state.input.text, converted);
      expect(c.state.input, isA<FileDecklist>());
      expect(c.state.input.baseName, 'elfnote');
      // Retour à Magic : le texte converti reste.
      c.selectGame(GameId.magic);
      expect(c.state.input.text, converted);
    });

    test('Magic and Pokémon texts are never touched', () async {
      final c = await cubit(yugioh: false);
      const text = '#main\n4 Lightning Bolt (2ED) 162\r\n';
      c.pasteText(text);
      expect(c.state.input.text, text);
      c.loadFile(name: 'deck.txt', text: text);
      expect(c.state.input.text, text);
    });
  });

  group('FT-118 AC-5 choosing another artwork at the preview', () {
    Future<ForgeCubit> previewing(String text) async {
      final c = await cubit();
      c.pasteText(text);
      await c.openPreview();
      return c;
    }

    test('a name gains the passcode of the artwork, and reads back', () async {
      final c = await previewing('3 Dark Magician');
      final card = c.state.preview!.cards.single;
      expect(card.name, 'Dark Magician');
      await c.openCard(card.key);
      final variants = c.state.preview!.openVariants!;
      expect(variants, hasLength(9));
      expect(variants.first.isCurrent, isTrue);
      c.selectVariant(variants.firstWhere((v) => v.number == '46986415'));
      expect(c.state.input.text, '3 Dark Magician 46986415');
      final e = parser.parseLine(c.state.input.text!)!;
      expect((e.setCode, e.number), ('ygo', '46986415'));
      expect(
        c.state.preview!.cards.single.thumbnailUrl.toString(),
        endsWith('/cards_small/46986415.jpg'),
      );
      // Un second choix réécrit la même ligne.
      c.selectVariant(variants.firstWhere((v) => v.number == '36996508'));
      expect(c.state.input.text, '3 Dark Magician 36996508');
    });

    test('a passcode line has its passcode replaced', () async {
      final c = await previewing('Main Deck\n3 46986414\n');
      await c.openCard(c.state.preview!.cards.single.key);
      c.selectVariant(
        c.state.preview!.openVariants!.firstWhere(
          (v) => v.number == '46986415',
        ),
      );
      expect(c.state.input.text, 'Main Deck\n3 46986415\n');
    });

    test(
      'no tokens, no language strip, a single artwork offers no other',
      () async {
        final c = await previewing('1 Accesscode Talker');
        final p = c.state.preview!;
        expect(p.tokens, isEmpty);
        expect(p.tokensLoading, isFalse);
        await c.openCard(p.cards.single.key);
        expect(c.state.preview!.openVariants, hasLength(1));
      },
    );
  });

  group('FT-118 AC-2 .ydk files', () {
    test('the base name loses .ydk like .txt', () {
      expect(
        const FileDecklist(name: 'elfnote.ydk', text: '').baseName,
        'elfnote',
      );
      expect(const FileDecklist(name: 'Deck.YDK', text: '').baseName, 'Deck');
      expect(const FileDecklist(name: 'deck.txt', text: '').baseName, 'deck');
      expect(const FileDecklist(name: 'deck.TXT', text: '').baseName, 'deck');
      expect(const FileDecklist(name: 'deck', text: '').baseName, 'deck');
      expect(
        const FileDecklist(name: 'a.ydk.pdf', text: '').baseName,
        'a.ydk.pdf',
      );
    });

    test('file pickers accept txt and ydk, whatever the game', () async {
      expect(decklistExtensions, ['txt', 'ydk']);
      List<String>? asked;
      final picker = WebDecklistPicker(
        pick: (extensions) async {
          asked = extensions;
          return null;
        },
      );
      await picker.pick();
      expect(asked, ['txt', 'ydk']);
    });
  });
}
