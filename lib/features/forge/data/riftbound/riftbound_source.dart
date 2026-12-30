import '../../domain/models/card_details.dart';
import '../../domain/models/card_face.dart';
import '../../domain/models/card_language.dart';
import '../../domain/models/card_suggestion.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/models/printing.dart';
import '../../domain/models/resolved_card.dart';
import '../../domain/pipeline/forge_event.dart';
import '../../domain/ports/card_resolver.dart';
import '../../domain/ports/printings_gateway.dart';
import 'riftbound_catalog.dart';
import 'riftbound_images.dart';

/// Riftbound sur le catalogue embarqué (FT-119) : résolution et autres
/// impressions, sans réseau.
///
/// - Une ligne `SET-NUM` est lue à ce code, sans repli sur le nom ; une
///   ligne sans code, par son nom (`RiftboundCatalog.named`), à l'impression
///   normale la plus ancienne.
/// - Une impression dont [images] n'a pas l'image (web : cinq jetons absents
///   de DotGG) prend l'impression suivante de la même carte qui en a une.
/// - Anglais seul : ni localisation ni autre langue.
class RiftboundSource implements CardResolver, PrintingsGateway {
  RiftboundSource({
    required Future<RiftboundCatalog> Function() catalog,
    this.images = RiftboundImages.riot,
  }) : _load = catalog;

  final Future<RiftboundCatalog> Function() _load;
  final RiftboundImages images;

  Future<RiftboundCatalog>? _catalog;

  /// Le catalogue, lu une fois ; une lecture en échec est retentée.
  Future<RiftboundCatalog> _open() {
    final known = _catalog;
    if (known != null) return known;
    final future = _load();
    _catalog = future;
    future.then<void>(
      (_) {},
      onError: (Object _) {
        if (identical(_catalog, future)) _catalog = null;
      },
    );
    return future;
  }

  // --- Résolution (AC-4) ----------------------------------------------------

  @override
  Future<ResolveResult> resolve(
    List<DeckEntry> entries, {
    ResolveProgressCallback? onProgress,
  }) async {
    final catalog = await _open();
    final uniques = <CardKey, DeckEntry>{};
    for (final e in entries) {
      uniques.putIfAbsent(e.key, () => e);
      if (e.backAsEntry case final back?) {
        uniques.putIfAbsent(back.key, () => back);
      }
    }
    onProgress?.call(uniques.length, 1, 1);
    final resolved = <CardKey, ResolvedCard>{};
    final notFound = <NotFoundCard>[];
    for (final e in uniques.values) {
      final card = _printed(catalog, _find(catalog, e));
      if (card == null) {
        notFound.add(
          NotFoundCard(name: e.name, setCode: e.setCode, number: e.number),
        );
      } else {
        resolved[e.key] = _resolved(catalog, card, e.key);
      }
    }
    return ResolveResult(resolved: resolved, notFound: notFound);
  }

  static RiftboundCard? _find(RiftboundCatalog catalog, DeckEntry e) {
    final set = e.setCode;
    final number = e.number;
    if (set != null && number != null) return catalog.byCode(set, number);
    return catalog.named(e.name).firstOrNull;
  }

  /// [card] si [images] l'a ; sinon l'impression suivante de la même carte
  /// qui a une image (puis les précédentes) ; `null` si aucune.
  RiftboundCard? _printed(RiftboundCatalog catalog, RiftboundCard? card) {
    if (card == null || images.print(card) != null) return card;
    final all = catalog.printingsOf(catalog.identityOf(card));
    final at = all.indexOf(card);
    for (final other in [...all.skip(at + 1), ...all.take(at)]) {
      if (images.print(other) != null) return other;
    }
    return null;
  }

  CardDetails _details(RiftboundCatalog catalog, RiftboundCard card) =>
      CardDetails(
        faceNames: [catalog.displayName(card)],
        artist: card.artist,
        setName: card.set.name,
        releaseYear: card.set.year,
      );

  ResolvedCard _resolved(
    RiftboundCatalog catalog,
    RiftboundCard card,
    CardKey key,
  ) => ResolvedCard(
    key: key,
    name: catalog.displayName(card),
    faces: [CardFace(side: FaceSide.front, imageUrl: images.print(card)!)],
    identity: catalog.identityOf(card),
    thumbnailUrl: images.thumbnail(card),
    set: card.set.code,
    number: card.number,
    details: _details(catalog, card),
  );

  /// FT-140 : une carte par nom écrit, à l'impression retenue pour ce nom ;
  /// ni jeton, ni carte sans image.
  Future<List<CardSuggestion>> names() async {
    final catalog = await _open();
    final names = {
      for (final card in catalog.cards)
        if (!card.isToken) catalog.displayName(card),
    };
    return [
      for (final name in names)
        if (_printed(catalog, catalog.named(name).firstOrNull) case final card?)
          CardSuggestion(
            name: name,
            thumbnailUrl: images.thumbnail(card),
            // La vignette est l'image entière, en WebP.
            imageUrl: images.thumbnail(card),
          ),
    ];
  }

  // --- Autres impressions (AC-5) --------------------------------------------

  Printing _printing(RiftboundCatalog catalog, RiftboundCard card) => Printing(
    set: card.set.code,
    setName: card.set.name,
    number: card.number,
    lang: CardLanguage.en.code,
    name: catalog.displayName(card),
    printedName: null,
    artist: card.artist,
    frameEffects: const [],
    releasedAt: DateTime(card.set.year),
    paper: true,
    digital: false,
    thumbnailUrl: images.thumbnail(card),
    layout: 'normal',
    faces: [CardFace(side: FaceSide.front, imageUrl: images.print(card)!)],
    details: _details(catalog, card),
  );

  /// Normale, alt-art, overnumbered, série spéciale, signée ; à variante
  /// égale, par rang d'extension puis par numéro. Une impression sans image
  /// n'est pas proposée. [multilingual] est sans effet.
  @override
  Future<List<Printing>> printings(
    String identity, {
    bool multilingual = true,
  }) async {
    final catalog = await _open();
    return [
      for (final card in catalog.printingsOf(identity))
        if (images.print(card) != null) _printing(catalog, card),
    ];
  }

  /// L'impression seule, en anglais.
  @override
  Future<List<Printing>> printLanguages(String set, String number) async {
    final catalog = await _open();
    final card = catalog.byCode(set, number);
    return [
      if (card != null && images.print(card) != null) _printing(catalog, card),
    ];
  }

  @override
  Future<List<Printing>> printingsIn(
    String identity,
    CardLanguage language,
  ) async => language == CardLanguage.en ? printings(identity) : const [];
}
