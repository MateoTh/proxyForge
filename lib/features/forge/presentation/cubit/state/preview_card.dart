import 'package:equatable/equatable.dart';

import '../../../domain/models/card_details.dart';
import '../../../domain/models/card_face.dart';
import '../../../domain/models/card_language.dart';
import '../../../domain/models/design.dart';
import '../../../domain/models/deck_entry.dart';
import '../../../domain/models/print_settings.dart';
import '../../../domain/ports/scan_source.dart';

/// Chargement des impressions de la carte ouverte dans l'Aperçu.
enum PrintingsLoad { idle, loading, ready, failed }

/// Une carte de l'Aperçu (FT-009). [key] est l'impression **affichée**
/// (`set-numéro`, même pour une ligne `1 Sol Ring` résolue) ; [decklistKey]
/// est la clé de la ligne à réécrire — elles convergent à la première
/// sélection. [originalKey] mémorise l'impression à l'ouverture.
class PreviewCard extends Equatable {
  const PreviewCard({
    required this.key,
    required this.originalKey,
    required this.name,
    required this.set,
    required this.number,
    required this.qty,
    required this.dfc,
    this.thumbnailUrl,
    this.backThumbnailUrl,
    this.identity,
    this.unknownFrame = false,
    CardKey? decklistKey,
    this._lineKeys,
    this.design,
    this.missingDesign,
    Uri? printThumbnailUrl,
    Uri? printBackThumbnailUrl,
    this.lang = CardLanguage.en,
    this.explicitLang,
    this.fallback = false,
    this.lowRes = false,
    this.printedName,
    this.large = const [],
    List<CardFace>? printLarge,
    this.details = const CardDetails(),
    this.sides,
  }) : decklistKey = decklistKey ?? key,
       printThumbnailUrl = printThumbnailUrl ?? thumbnailUrl,
       printBackThumbnailUrl = printBackThumbnailUrl ?? backThumbnailUrl,
       _printLarge = printLarge ?? large;

  final CardKey key;
  final CardKey decklistKey;
  final CardKey originalKey;
  final String name;
  final String set;
  final String number;
  final int qty;
  final bool dfc;
  final Uri? thumbnailUrl;

  /// Vignette du verso (FT-064) : le badge ⧉ de la tuile la montre.
  final Uri? backThumbnailUrl;
  final String? identity;

  /// Cadre non reconnu (FT-063) : upscalée en entier, badge ⓘ sous 100 %.
  final bool unknownFrame;

  /// Design de Mes designs porté par ce groupe (FT-077) ; [key] vaut alors
  /// `perso-<id>`, [set] / [number] restent l'impression de la ligne.
  final Design? design;

  /// Nom d'un `[perso: <nom>]` sans image (FT-077) : la tuile le redemande.
  final String? missingDesign;

  /// Vignettes Scryfall de l'impression, pour « Revenir à Scryfall ».
  final Uri? printThumbnailUrl;
  final Uri? printBackThumbnailUrl;

  /// Langue imprimée (FT-079), langue choisie à la main (`[xx]`), repli sur
  /// l'anglais faute d'impression, image basse définition, nom imprimé.
  final CardLanguage lang;
  final CardLanguage? explicitLang;
  final bool fallback;
  final bool lowRes;
  final String? printedName;

  /// Images d'impression de chaque face, avec leur source (FT-084, vue
  /// grande carte) : png / large Scryfall, scan Gatherer, design perso.
  /// Toujours tirées du même objet que la vignette.
  final List<CardFace> large;

  /// Images Scryfall de l'impression, pour « Revenir à Scryfall ».
  final List<CardFace> _printLarge;

  /// Noms et artistes de face, édition, année, cadre (FT-084).
  final CardDetails details;

  /// Côtés à imprimer choisis pour ces exemplaires (FT-139) ; `null` : le
  /// réglage du deck. Ils font partie de [key], comme la langue : deux lignes
  /// du même art et de côtés différents sont deux groupes.
  final TwoSidedPrint? sides;

  /// La clé du groupe d'art [art] et de côtés [sides] (`khm-114#back`).
  static CardKey keyFor(CardKey art, TwoSidedPrint? sides) =>
      sides == null ? art : CardKey('${art.value}#${sides.name}');

  /// [key] sans les côtés à imprimer : l'art seul.
  CardKey get artKey {
    final suffix = sides == null ? '' : '#${sides!.name}';
    final value = key.value;
    return suffix.isNotEmpty && value.endsWith(suffix)
        ? CardKey(value.substring(0, value.length - suffix.length))
        : key;
  }

  /// L'exception à montrer sur la tuile face au réglage [deck] : aucune pour
  /// une carte à une face, ou si elle dit la même chose que le réglage.
  TwoSidedPrint? exceptionTo(TwoSidedPrint deck) =>
      dfc && sides != deck ? sides : null;

  /// Image grande de la face [side], `null` si elle n'est pas connue.
  CardFace? largeOf(FaceSide side) {
    for (final f in large) {
      if (f.side == side) return f;
    }
    return null;
  }

  /// Clé de l'impression de la ligne, design ou non.
  CardKey get printKey => CardKey('$set-$number');

  /// Clé comparée aux variantes de la bande (FT-080 AC-0) : l'impression,
  /// toutes langues confondues ; un groupe sur un design n'en a aucune.
  CardKey get variantKey => design == null ? printKey : key;

  /// Clés des lignes de decklist portées par ce groupe (FT-065) : plusieurs
  /// quand deux lignes désignent la même impression (`1 Plains` résolue et
  /// `2 Plains (OTJ) 272`).
  Set<CardKey> get lineKeys => _lineKeys ?? {decklistKey};
  final Set<CardKey>? _lineKeys;

  /// Identité de la carte (FT-065) : ses groupes partagent l'`oracle_id` ;
  /// sans lui, la ligne est sa propre carte.
  String get groupId => identity ?? decklistKey.value;

  bool get modified => artKey != originalKey;

  String get code => '${set.toUpperCase()} $number';

  /// FT-082 : le même groupe, sans « basse déf. » (Gatherer a l'image) ;
  /// FT-084 : avec [scan], l'image grande est celle de Gatherer.
  PreviewCard sharpened({Scan? scan}) => PreviewCard(
    key: key,
    decklistKey: decklistKey,
    originalKey: originalKey,
    name: name,
    set: set,
    number: number,
    qty: qty,
    dfc: dfc,
    thumbnailUrl: thumbnailUrl,
    backThumbnailUrl: backThumbnailUrl,
    identity: identity,
    unknownFrame: unknownFrame,
    lineKeys: _lineKeys,
    design: design,
    missingDesign: missingDesign,
    printThumbnailUrl: printThumbnailUrl,
    printBackThumbnailUrl: printBackThumbnailUrl,
    lang: lang,
    explicitLang: explicitLang,
    fallback: fallback,
    printedName: printedName,
    large: scan == null || design != null
        ? large
        : [
            CardFace(
              side: FaceSide.front,
              imageUrl: scan.front,
              source: CardFace.gatherer,
            ),
            if (scan.back case final back?)
              CardFace(
                side: FaceSide.back,
                imageUrl: back,
                source: CardFace.gatherer,
              ),
          ],
    printLarge: _printLarge,
    details: details,
    sides: sides,
  );

  PreviewCard withQty(int qty) => PreviewCard(
    key: key,
    decklistKey: decklistKey,
    originalKey: originalKey,
    name: name,
    set: set,
    number: number,
    qty: qty,
    dfc: dfc,
    thumbnailUrl: thumbnailUrl,
    backThumbnailUrl: backThumbnailUrl,
    identity: identity,
    unknownFrame: unknownFrame,
    lineKeys: _lineKeys,
    design: design,
    missingDesign: missingDesign,
    printThumbnailUrl: printThumbnailUrl,
    printBackThumbnailUrl: printBackThumbnailUrl,
    lang: lang,
    explicitLang: explicitLang,
    fallback: fallback,
    lowRes: lowRes,
    printedName: printedName,
    large: large,
    printLarge: _printLarge,
    details: details,
    sides: sides,
  );

  /// Le même groupe, langue choisie à la main [chosen] (`null` : suit la
  /// préférence) ; la clé est recalculée à la reconstruction (FT-080).
  PreviewCard withExplicitLang(CardLanguage? chosen) => PreviewCard(
    key: key,
    decklistKey: decklistKey,
    originalKey: originalKey,
    name: name,
    set: set,
    number: number,
    qty: qty,
    dfc: dfc,
    thumbnailUrl: thumbnailUrl,
    backThumbnailUrl: backThumbnailUrl,
    identity: identity,
    unknownFrame: unknownFrame,
    lineKeys: _lineKeys,
    design: design,
    missingDesign: missingDesign,
    printThumbnailUrl: printThumbnailUrl,
    printBackThumbnailUrl: printBackThumbnailUrl,
    lang: lang,
    explicitLang: chosen,
    fallback: fallback,
    lowRes: lowRes,
    printedName: printedName,
    large: large,
    printLarge: _printLarge,
    details: details,
    sides: sides,
  );

  /// Le même groupe, côtés à imprimer [value] (FT-139).
  PreviewCard withSides(TwoSidedPrint? value) => PreviewCard(
    key: keyFor(artKey, value),
    decklistKey: decklistKey,
    originalKey: originalKey,
    name: name,
    set: set,
    number: number,
    qty: qty,
    dfc: dfc,
    thumbnailUrl: thumbnailUrl,
    backThumbnailUrl: backThumbnailUrl,
    identity: identity,
    unknownFrame: unknownFrame,
    lineKeys: _lineKeys,
    design: design,
    missingDesign: missingDesign,
    printThumbnailUrl: printThumbnailUrl,
    printBackThumbnailUrl: printBackThumbnailUrl,
    lang: lang,
    explicitLang: explicitLang,
    fallback: fallback,
    lowRes: lowRes,
    printedName: printedName,
    large: large,
    printLarge: _printLarge,
    details: details,
    sides: value,
  );

  /// Le même groupe sur sa propre ligne `qty Nom (SET) numéro` (FT-065) :
  /// après une réécriture par `rewriteCardLines`, la clé de ligne est
  /// l'impression. [dropMissing] : sans le design manquant (FT-099,
  /// « Garder CODE »).
  PreviewCard onOwnLine(int qty, {bool dropMissing = false}) => PreviewCard(
    key: key,
    decklistKey: design == null && lang == CardLanguage.en ? artKey : printKey,
    originalKey: originalKey,
    name: name,
    set: set,
    number: number,
    qty: qty,
    dfc: dfc,
    thumbnailUrl: thumbnailUrl,
    backThumbnailUrl: backThumbnailUrl,
    identity: identity,
    unknownFrame: unknownFrame,
    design: design,
    missingDesign: dropMissing ? null : missingDesign,
    printThumbnailUrl: printThumbnailUrl,
    printBackThumbnailUrl: printBackThumbnailUrl,
    lang: lang,
    explicitLang: explicitLang,
    fallback: fallback,
    lowRes: lowRes,
    printedName: printedName,
    large: large,
    printLarge: _printLarge,
    details: details,
    sides: sides,
  );

  /// Deux lignes de la même impression : un seul groupe (FT-065).
  PreviewCard mergedWith(PreviewCard other) => PreviewCard(
    key: key,
    decklistKey: decklistKey,
    originalKey: originalKey,
    name: name,
    set: set,
    number: number,
    qty: qty + other.qty,
    dfc: dfc,
    thumbnailUrl: thumbnailUrl,
    backThumbnailUrl: backThumbnailUrl,
    identity: identity,
    unknownFrame: unknownFrame,
    lineKeys: {...lineKeys, ...other.lineKeys},
    design: design,
    missingDesign: missingDesign ?? other.missingDesign,
    printThumbnailUrl: printThumbnailUrl,
    printBackThumbnailUrl: printBackThumbnailUrl,
    lang: lang,
    explicitLang: explicitLang,
    fallback: fallback,
    lowRes: lowRes,
    printedName: printedName,
    large: large,
    printLarge: _printLarge,
    details: details,
    sides: sides,
  );

  /// Le groupe habillé de [d] (FT-077) : clé `perso-<id>`, vignettes du
  /// design, même impression de ligne.
  PreviewCard withDesign(Design d) => PreviewCard(
    key: keyFor(CardKey('perso-${d.id}'), sides),
    decklistKey: printKey,
    originalKey: originalKey,
    name: name,
    set: set,
    number: number,
    qty: qty,
    dfc: dfc,
    thumbnailUrl: Uri.file(d.frontPath),
    backThumbnailUrl: switch (d.backPath) {
      final back? => Uri.file(back),
      null => printBackThumbnailUrl,
    },
    identity: identity,
    design: d,
    printThumbnailUrl: printThumbnailUrl,
    printBackThumbnailUrl: printBackThumbnailUrl,
    lang: lang,
    explicitLang: explicitLang,
    fallback: fallback,
    lowRes: lowRes,
    printedName: printedName,
    large: [
      CardFace(
        side: FaceSide.front,
        imageUrl: Uri.file(d.frontPath),
        source: CardFace.design,
      ),
      if (d.backPath case final back?)
        CardFace(
          side: FaceSide.back,
          imageUrl: Uri.file(back),
          source: CardFace.design,
        )
      else
        ..._printLarge.where((f) => f.side == FaceSide.back),
    ],
    printLarge: _printLarge,
    details: details,
    sides: sides,
  );

  /// Le groupe rendu à l'impression Scryfall de sa ligne (FT-077).
  PreviewCard withoutDesign() => PreviewCard(
    key: keyFor(printKey, sides),
    decklistKey: printKey,
    originalKey: originalKey,
    name: name,
    set: set,
    number: number,
    qty: qty,
    dfc: dfc,
    thumbnailUrl: printThumbnailUrl,
    backThumbnailUrl: printBackThumbnailUrl,
    identity: identity,
    explicitLang: explicitLang,
    large: _printLarge,
    details: details,
    sides: sides,
  );

  PreviewCard withPrinting({
    required String set,
    required String number,
    required Uri? thumbnailUrl,
    Uri? backThumbnailUrl,
    bool? unknownFrame,
    List<CardFace> large = const [],
    CardDetails details = const CardDetails(),
  }) {
    final newKey = CardKey('$set-$number');
    return PreviewCard(
      key: keyFor(newKey, sides),
      decklistKey: newKey,
      originalKey: originalKey,
      name: name,
      set: set,
      number: number,
      qty: qty,
      dfc: dfc,
      thumbnailUrl: thumbnailUrl,
      backThumbnailUrl: backThumbnailUrl,
      identity: identity,
      unknownFrame: unknownFrame ?? this.unknownFrame,
      missingDesign: missingDesign,
      explicitLang: explicitLang,
      large: large,
      details: details,
      sides: sides,
    );
  }

  @override
  List<Object?> get props => [
    key,
    decklistKey,
    originalKey,
    name,
    set,
    number,
    qty,
    dfc,
    thumbnailUrl,
    backThumbnailUrl,
    identity,
    unknownFrame,
    lineKeys,
    design,
    missingDesign,
    printThumbnailUrl,
    printBackThumbnailUrl,
    lang,
    explicitLang,
    fallback,
    lowRes,
    printedName,
    large,
    _printLarge,
    details,
    sides,
  ];
}
