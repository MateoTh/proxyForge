import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcana_card_search.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcana_gateway.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcana_source.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/source_error.dart';

LorcanaCard card(
  String ref,
  String name,
  String? version, {
  int year = 2024,
  LorcanaKind kind = LorcanaKind.normal,
  CardLanguage lang = CardLanguage.en,
}) => LorcanaCard(
  ref: ref,
  group: '9',
  number: ref,
  name: name,
  version: version,
  kind: kind,
  artist: null,
  setName: 'Set',
  releasedAt: DateTime(year),
  imageUrl: Uri.parse('https://l/${lang.code}/$ref.jpg'),
  thumbnailUrl: Uri.parse('https://l/${lang.code}/$ref-t.jpg'),
  imageLang: lang,
  location: false,
);

class _Gateway implements LorcanaGateway {
  final List<CardLanguage> asked = [];
  bool down = false;

  @override
  String get sourceName => 'LorcanaJSON';

  @override
  String get sourceHost => 'lorcanajson.org';

  @override
  List<CardLanguage> get languages => lorcanaLanguages;

  @override
  Future<List<LorcanaCard>> cards(CardLanguage lang) async {
    asked.add(lang);
    if (down) throw const SourceNetworkError(attempts: 1, timeoutSeconds: 8);
    return switch (lang) {
      CardLanguage.fr => [
        card('1', 'Elsa', 'Reine des neiges', lang: CardLanguage.fr),
        card('4', 'Libérée, délivrée', null, lang: CardLanguage.fr),
      ],
      _ => [
        card('1', 'Elsa', 'Snow Queen'),
        card('2', 'Elsa', 'Snow Queen', year: 2025, kind: LorcanaKind.promo),
        card('3', 'Elsa', 'Ice Maker'),
        card('4', 'Let It Go', null),
      ],
    };
  }
}

/// FT-140 AC-4, AC-6 : la recherche Lorcana, dans l'index gardé.
void main() {
  late _Gateway gateway;
  late LorcanaCardSearch search;

  setUp(() {
    gateway = _Gateway();
    search = LorcanaCardSearch(source: LorcanaSource(gateway: gateway));
  });

  test('AC-4 nothing is downloaded before the field is used', () async {
    expect(gateway.asked, isEmpty);
    await search.prepare(language: CardLanguage.en);
    expect(gateway.asked, [CardLanguage.en]);
    await search.search('els', language: CardLanguage.en);
    expect(gateway.asked, [CardLanguage.en]);
  });

  test('AC-4 one row per card, in order', () async {
    final found = await search.search('els', language: CardLanguage.en);
    expect(
      [for (final c in found) c.name],
      ['Elsa - Ice Maker', 'Elsa - Snow Queen'],
    );
    // L'impression retenue par l'app : la plus récente.
    expect(found.last.thumbnailUrl, Uri.parse('https://l/en/2-t.jpg'));
  });

  test('AC-6 the preferred language and English', () async {
    final song = (await search.search(
      'liberee',
      language: CardLanguage.fr,
    )).single;
    expect((song.name, song.printedName), ('Let It Go', 'Libérée, délivrée'));
    expect(song.thumbnailUrl, Uri.parse('https://l/fr/4-t.jpg'));
    expect(song.imageUrl, Uri.parse('https://l/fr/4.jpg'), reason: 'AC-18');
    expect(
      (await search.search('let', language: CardLanguage.fr)).single.name,
      'Let It Go',
    );
    expect(gateway.asked, unorderedEquals([CardLanguage.en, CardLanguage.fr]));
  });

  test('AC-11 without the index, an error, then a new attempt', () async {
    gateway.down = true;
    await expectLater(
      search.search('els', language: CardLanguage.en),
      throwsA(isA<SourceError>()),
    );
    gateway.down = false;
    expect(await search.search('els', language: CardLanguage.en), hasLength(2));
  });
}
