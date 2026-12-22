import 'package:equatable/equatable.dart';

import '../../domain/art_filters.dart';
import '../../domain/copy_slots.dart';
import '../../domain/crop_frame.dart';
import '../../domain/design_library.dart';
import '../../domain/language_binding.dart';
import '../../domain/models/card_details.dart';
import '../../domain/models/card_face.dart';
import '../../domain/models/card_language.dart';
import '../../domain/models/custom_layout.dart';
import '../../domain/models/design.dart';
import '../../domain/models/pdf_document.dart';
import '../../domain/models/print_plan.dart';
import '../../domain/models/cache_stats.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/models/decklist_parse_result.dart';
import '../../domain/models/forge_failure.dart';
import '../../domain/models/forge_settings.dart';
import '../../domain/models/printing.dart';
import '../../domain/models/render_sample.dart';
import '../../domain/models/related_part.dart';
import '../../domain/ports/pickers.dart' show deckArchiveExtension;
import '../../domain/ports/scan_source.dart';
import '../../domain/print_languages.dart';
import '../../domain/printing_catalog.dart';
import '../../domain/token_pairer.dart';
import '../../domain/models/engine_status.dart';
import '../../domain/pipeline/forge_event.dart';
import 'deck_transfer_state.dart';

export 'deck_transfer_state.dart';

enum ForgePhase { idle, running, done, failed, preview }

/// Decklist chargée : rien, un fichier, ou du texte collé.
sealed class DecklistInput extends Equatable {
  const DecklistInput();

  String? get text;

  /// `<nom sans .txt ni .ydk>` ou `decklist`.
  String get baseName;
}

class NoDecklist extends DecklistInput {
  const NoDecklist();

  @override
  String? get text => null;

  @override
  String get baseName => 'decklist';

  @override
  List<Object?> get props => const [];
}

class FileDecklist extends DecklistInput {
  const FileDecklist({required this.name, required this.text});

  final String name;

  @override
  final String text;

  @override
  String get baseName {
    // FT-118 : `.ydk` comme `.txt`.
    final lower = name.toLowerCase();
    // FT-121 : un deck importé garde le nom de son ZIP.
    return lower.endsWith('.txt') ||
            lower.endsWith('.ydk') ||
            lower.endsWith('.$deckArchiveExtension')
        ? name.substring(0, name.length - 4)
        : name;
  }

  @override
  List<Object?> get props => [name, text];
}

class PastedDecklist extends DecklistInput {
  const PastedDecklist(this.text);

  @override
  final String text;

  @override
  String get baseName => 'decklist';

  @override
  List<Object?> get props => [text];
}

enum ForgeStep { parse, resolve, download, upscale, pdf }

enum StepStatus { todo, active, done, skipped }

/// Une image du run (FT-096) : une face de carte, dans l'ordre du
/// téléchargement.
class RunImage extends Equatable {
  const RunImage({required this.name, this.path, this.ready = false});

  /// Nom de la carte.
  final String name;

  /// Chemin de l'image téléchargée ; `null` tant qu'elle ne l'est pas.
  final String? path;

  /// Upscalée (cache ou moteur), ou upscale sauté : l'image est celle qui
  /// sera imprimée.
  final bool ready;

  RunImage copyWith({String? path, bool? ready}) =>
      RunImage(name: name, path: path ?? this.path, ready: ready ?? this.ready);

  @override
  List<Object?> get props => [name, path, ready];
}

/// L'avancement d'un run, pour l'écran En cours (FT-096) : le compteur de
/// l'étape active, sa barre, et les images de la grille.
class RunProgress extends Equatable {
  const RunProgress({
    this.images = const [],
    this.done,
    this.total,
    this.fraction,
    this.found,
    this.cacheHits = 0,
    this.imageCount = 0,
    this.blendPercent,
  });

  final List<RunImage> images;

  /// Compteur de l'étape active, en images ; `null` : pas de compteur.
  final int? done;
  final int? total;

  /// Barre du compteur, 0..1 ; `null` : indéterminée.
  final double? fraction;

  /// Cartes résolues ; `null` avant la fin de la résolution.
  final int? found;

  /// Images reprises du cache pendant le téléchargement.
  final int cacheHits;

  /// Images à télécharger.
  final int imageCount;

  /// Part d'upscale de l'illustration (FT-069) ; `null` hors mélange.
  final int? blendPercent;

  RunProgress copyWith({
    List<RunImage>? images,
    Object? done = _unset,
    Object? total = _unset,
    Object? fraction = _unset,
    int? found,
    int? cacheHits,
    int? imageCount,
    int? blendPercent,
  }) => RunProgress(
    images: images ?? this.images,
    done: done == _unset ? this.done : done as int?,
    total: total == _unset ? this.total : total as int?,
    fraction: fraction == _unset ? this.fraction : fraction as double?,
    found: found ?? this.found,
    cacheHits: cacheHits ?? this.cacheHits,
    imageCount: imageCount ?? this.imageCount,
    blendPercent: blendPercent ?? this.blendPercent,
  );

  @override
  List<Object?> get props => [
    images,
    done,
    total,
    fraction,
    found,
    cacheHits,
    imageCount,
    blendPercent,
  ];
}

/// FT-109 : temps restant de l'étape Upscale (desktop). [remaining] `null` :
/// l'estimation n'est pas encore fiable (« Estimation… »).
class StepEta extends Equatable {
  const StepEta([this.remaining]);

  final Duration? remaining;

  @override
  List<Object?> get props => [remaining];
}

class StepProgress extends Equatable {
  const StepProgress({
    required this.step,
    required this.status,
    this.detail = '',
    this.fraction,
    this.eta,
  });

  final ForgeStep step;
  final StepStatus status;

  /// Sous-texte mono à droite du titre.
  final String detail;

  /// `null` = indéterminé.
  final double? fraction;

  /// FT-109 : temps restant (étape Upscale en cours) ; `null` : rien.
  final StepEta? eta;

  int get number => step.index + 1;

  StepProgress copyWith({
    StepStatus? status,
    String? detail,
    Object? fraction = _unset,
    Object? eta = _unset,
  }) => StepProgress(
    step: step,
    status: status ?? this.status,
    detail: detail ?? this.detail,
    fraction: fraction == _unset ? this.fraction : fraction as double?,
    eta: eta == _unset ? this.eta : eta as StepEta?,
  );

  @override
  List<Object?> get props => [step, status, detail, fraction, eta];
}

class RunSummary extends Equatable {
  const RunSummary({required this.lineCount, required this.cardCount});

  final int lineCount;
  final int cardCount;

  @override
  List<Object?> get props => [lineCount, cardCount];
}

/// Le PDF imprimable écrit (FT-011). `pageCount == 0` : aucun fichier.
class PdfOutcome extends Equatable {
  const PdfOutcome({
    required this.path,
    required this.pageCount,
    required this.bytes,
    required this.paper,
    required this.duplexPages,
    this.kind = PdfDocumentKind.single,
    this.plan,
  });

  final String path;
  final int pageCount;
  final int bytes;

  /// Libellé du papier (`A3`).
  final String paper;

  /// Pages `1..duplexPages` en recto-verso, les suivantes en simple face
  /// (FT-015). `0` : tout simple face ; `== pageCount` : tout recto-verso.
  final int duplexPages;

  /// Nature du fichier (FT-054) : `single`, ou l'une des deux moitiés d'un
  /// plan scindé — c'est elle qui nomme sa section à Terminé.
  final PdfDocumentKind kind;

  /// Plan d'impression du PDF écrit (FT-046) : les vignettes mobiles se
  /// rendent depuis lui. Hors égalité (charge utile, arrive avec le PDF).
  final PrintPlan? plan;

  String get name => path.split(RegExp(r'[\\/]')).last;

  /// Une feuille recto-verso porte deux pages.
  int get sheets => duplexPages ~/ 2 + (pageCount - duplexPages);

  @override
  List<Object?> get props => [path, pageCount, bytes, paper, duplexPages, kind];
}

/// Sortie du run : le ou les PDF (FT-011, seule sortie depuis FT-095).
class ForgeOutcome extends Equatable {
  const ForgeOutcome({this.pdfs = const []});

  /// Les PDF écrits (FT-054) : un seul, ou le recto-verso puis le recto.
  final List<PdfOutcome> pdfs;

  /// Premier PDF, quand un seul fichier a du sens (chemin à révéler, plan).
  PdfOutcome? get pdf => pdfs.isEmpty ? null : pdfs.first;

  /// Fichier à révéler : le premier PDF.
  String? get revealPath => pdf?.path;

  @override
  List<Object?> get props => [pdfs];
}

class ForgeWarnings extends Equatable {
  const ForgeWarnings({
    this.unrecognized = const [],
    this.notFound = const [],
    this.upscaleSkipped,
    this.sheetFill,
  });

  final List<UnrecognizedLine> unrecognized;
  final List<NotFoundCard> notFound;

  /// `null` si l'upscale a eu lieu ; sinon la raison, qui choisit la copy.
  final UpscaleSkipReason? upscaleSkipped;

  /// Dernière feuille incomplète (FT-017) ; `null` : pleine ou sans PDF.
  final SheetFill? sheetFill;

  int get count =>
      unrecognized.length +
      notFound.length +
      (upscaleSkipped != null ? 1 : 0) +
      (sheetFill != null ? 1 : 0);

  bool get isEmpty => count == 0;

  /// Les mêmes avertissements sans l'upscale ignoré : sur mobile et sur le
  /// web, le moteur n'existe pas, le signaler ne sert à rien (FT-088).
  ForgeWarnings get withoutUpscale => ForgeWarnings(
    unrecognized: unrecognized,
    notFound: notFound,
    sheetFill: sheetFill,
  );

  ForgeWarnings copyWith({
    List<UnrecognizedLine>? unrecognized,
    List<NotFoundCard>? notFound,
    UpscaleSkipReason? upscaleSkipped,
    Object? sheetFill = _unset,
  }) => ForgeWarnings(
    unrecognized: unrecognized ?? this.unrecognized,
    notFound: notFound ?? this.notFound,
    upscaleSkipped: upscaleSkipped ?? this.upscaleSkipped,
    sheetFill: sheetFill == _unset ? this.sheetFill : sheetFill as SheetFill?,
  );

  @override
  List<Object?> get props => [
    unrecognized,
    notFound,
    upscaleSkipped,
    sheetFill,
  ];
}

/// Chargement des impressions de la carte ouverte dans l'Aperçu.
enum PrintingsLoad { idle, loading, ready, failed }

const Object _unset = Object();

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

  bool get modified => key != originalKey;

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
  );

  /// Le même groupe sur sa propre ligne `qty Nom (SET) numéro` (FT-065) :
  /// après une réécriture par `rewriteCardLines`, la clé de ligne est
  /// l'impression. [dropMissing] : sans le design manquant (FT-099,
  /// « Garder CODE »).
  PreviewCard onOwnLine(int qty, {bool dropMissing = false}) => PreviewCard(
    key: key,
    decklistKey: key == printKey || (design == null && lang == CardLanguage.en)
        ? key
        : printKey,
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
  );

  /// Le groupe habillé de [d] (FT-077) : clé `perso-<id>`, vignettes du
  /// design, même impression de ligne.
  PreviewCard withDesign(Design d) => PreviewCard(
    key: CardKey('perso-${d.id}'),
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
  );

  /// Le groupe rendu à l'impression Scryfall de sa ligne (FT-077).
  PreviewCard withoutDesign() => PreviewCard(
    key: printKey,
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
      key: newKey,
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
  ];
}

/// Une image en cours de cadrage (FT-077) : le fichier et son cadre.
class CropSide extends Equatable {
  const CropSide({required this.sourcePath, required this.frame});

  final String sourcePath;
  final CropFrame frame;

  @override
  List<Object?> get props => [sourcePath, frame];
}

/// Le dialogue (desktop) / la feuille (mobile) de cadrage (FT-077) : recto,
/// verso perso éventuel (double face), et ce que la confirmation fera —
/// appliquer à [applyTo] exemplaires de [target], ou remplacer [replacing].
class CropSession extends Equatable {
  const CropSession({
    required this.sourcePath,
    required this.frame,
    required this.cardName,
    required this.code,
    required this.suggestedName,
    required this.applyTo,
    this.dfc = false,
    this.back,
    this.target,
    this.replacing,
  });

  final String sourcePath;
  final CropFrame frame;
  final String cardName;

  /// Impression de la ligne (`M11 149`), pour la colonne « Pour ».
  final String code;
  final String suggestedName;
  final int applyTo;
  final bool dfc;
  final CropSide? back;

  /// Groupe visé par « Enregistrer et appliquer ».
  final CardKey? target;

  /// « Remplacer l'image… » : le design dont on change les images.
  final Design? replacing;

  String get fileName => sourcePath.split(RegExp(r'[/\\]')).last;

  CropSession copyWith({CropFrame? frame, Object? back = _unset}) =>
      CropSession(
        sourcePath: sourcePath,
        frame: frame ?? this.frame,
        cardName: cardName,
        code: code,
        suggestedName: suggestedName,
        applyTo: applyTo,
        dfc: dfc,
        back: back == _unset ? this.back : back as CropSide?,
        target: target,
        replacing: replacing,
      );

  @override
  List<Object?> get props => [
    sourcePath,
    frame,
    cardName,
    code,
    suggestedName,
    applyTo,
    dfc,
    back,
    target,
    replacing,
  ];
}

/// Message d'erreur de Mes designs (FT-077).
enum DesignNotice { unreadable, saveFailed }

/// Segmenté de la section Jetons (maquette refs/jetons) : un jeton par
/// face, ou simple face.
enum TokenMode { single, duplex }

/// Une entrée du panneau « Choisir le dos » (FT-022) : le jeton, s'il est
/// le dos courant du recto ouvert, et le recto dont il est déjà le dos.
class BackChoice extends Equatable {
  const BackChoice({
    required this.token,
    required this.selected,
    this.busyWith,
  });

  final PreviewToken token;
  final bool selected;

  /// Nom du recto qui porte déjà ce jeton au dos ; `null` sinon.
  final String? busyWith;

  @override
  List<Object?> get props => [token, selected, busyWith];
}

/// Un jeton de l'Aperçu (FT-022) : la tuile, sa nature, et s'il s'imprime.
class PreviewToken extends Equatable {
  const PreviewToken({
    required this.card,
    required this.kind,
    required this.enabled,
    this.creators = const {},
  });

  final PreviewCard card;
  final CardKind kind;
  final bool enabled;

  /// Cartes qui créent ce jeton (FT-024) : l'appariement automatique ne met
  /// pas dos à dos deux jetons d'une même carte.
  final Set<CardKey> creators;

  CardKey get key => card.key;

  PreviewToken copyWith({PreviewCard? card, bool? enabled}) => PreviewToken(
    card: card ?? this.card,
    kind: kind,
    enabled: enabled ?? this.enabled,
    creators: creators,
  );

  @override
  List<Object?> get props => [card, kind, enabled, creators];
}

/// Un exemplaire d'une carte (FT-122) : la carte ([PreviewCard.groupId])
/// et sa place dans l'éventail, à partir de 0.
class CopyRef extends Equatable {
  const CopyRef(this.groupId, this.index);

  final String groupId;
  final int index;

  @override
  List<Object?> get props => [groupId, index];
}

/// Art d'un exemplaire (FT-122) : la signature d'un groupe, stable quand
/// l'Aperçu est reconstruit — impression et langue choisie, ou design.
class CopyArt extends Equatable {
  const CopyArt({this.print, this.lang, this.design, this.missing});

  /// Impression `set-numéro` (sans langue) ; `null` pour un design.
  final CardKey? print;

  /// Langue choisie à la main (`[xx]`) ; `null` : la préférence.
  final CardLanguage? lang;

  /// Id du design perso porté.
  final String? design;

  /// Nom d'un design manquant (`[perso: nom]` sans image).
  final String? missing;

  /// L'art du groupe [card].
  factory CopyArt.of(PreviewCard card) {
    if (card.design case final d?) return CopyArt(design: d.id);
    if (card.missingDesign case final name?) {
      return CopyArt(print: card.printKey, missing: name);
    }
    return CopyArt(print: card.printKey, lang: card.explicitLang);
  }

  /// Libellé de test et de débogage : `OTJ 272`, `OTJ 272 [fr]`,
  /// `perso:<id>`, `manquant:<nom>`.
  String get label {
    if (design case final id?) return 'perso:$id';
    if (missing case final name?) return 'manquant:$name';
    final value = print?.value ?? '';
    final dash = value.indexOf('-');
    final code = dash < 0
        ? value.toUpperCase()
        : '${value.substring(0, dash).toUpperCase()} ${value.substring(dash + 1)}';
    return lang == null ? code : '$code [${lang!.code}]';
  }

  @override
  List<Object?> get props => [print, lang, design, missing];
}

/// Catégories repliables du panneau du bas (FT-123).
enum ArtCategory { designs, applied, printings }

/// Mode de la vue grande carte (FT-084) : les tuiles de la grille, ou les
/// impressions de la bande.
enum ZoomMode { cards, printings }

/// Vue grande carte ouverte (FT-084) : la carte montrée (ou la carte ouverte
/// en mode impressions), la variante montrée en mode impressions, la face.
class ZoomSession extends Equatable {
  const ZoomSession({
    required this.mode,
    required this.card,
    this.variant,
    this.face = FaceSide.front,
  });

  final ZoomMode mode;
  final CardKey card;
  final CardKey? variant;
  final FaceSide face;

  ZoomSession copyWith({CardKey? card, CardKey? variant, FaceSide? face}) =>
      ZoomSession(
        mode: mode,
        card: card ?? this.card,
        variant: variant ?? this.variant,
        face: face ?? this.face,
      );

  @override
  List<Object?> get props => [mode, card, variant, face];
}

class PreviewState extends Equatable {
  const PreviewState({
    required this.summary,
    this.loading = false,
    this.skeletonCount = 0,
    this.cards = const [],
    this.tokens = const [],
    this.tokensLoading = false,
    this.tokenDuplex = true,
    this.tokenPins = const {},
    this.backPicker,
    this.tokensOpen = false,
    this.warnings = const ForgeWarnings(),
    this.open,
    this.catalogs = const {},
    this.printings = PrintingsLoad.idle,
    this.printColors = false,
    this.originals = const {},
    this.undo,
    this.designs = const DesignLibrary([]),
    this.crop,
    this.notice,
    this.preferredLanguage = CardLanguage.en,
    this.languageFallbacks = const [],
    this.fallbacksOpen = false,
    this.languageProgress,
    this.printLanguages = const {},
    this.printLanguagesFailed = const {},
    this.languagePrintings = const {},
    this.sharp = const {},
    this.scans = const {},
    this.flipped = const {},
    this.zoom,
    this.copySlots = const {},
    this.openCopy,
    this.flippedCopies = const {},
    this.filters = ArtFilters.none,
    this.fill,
  });

  final RunSummary summary;
  final bool loading;

  /// Squelettes pendant la résolution : une par carte unique parsée.
  final int skeletonCount;
  final List<PreviewCard> cards;

  /// Jetons, emblèmes et donjons (FT-022) : ceux de la section `// Jetons`
  /// d'abord, puis les propositions détectées.
  final List<PreviewToken> tokens;

  /// Détection et résolution des jetons en cours (les cartes sont déjà là).
  final bool tokensLoading;

  /// Jetons imprimés recto-verso, un par face (FT-024) ; défaut oui.
  final bool tokenDuplex;

  /// Dos choisis par l'utilisateur : `recto → dos` (`null` : simple face).
  final Map<CardKey, CardKey?> tokenPins;

  /// Recto dont le panneau « Choisir le dos » est ouvert ; exclusif du
  /// panneau d'impressions ([open]).
  final CardKey? backPicker;

  /// Écran Jetons mobile ouvert (FT-048) : sous-écran de l'Aperçu.
  final bool tokensOpen;
  final ForgeWarnings warnings;

  /// Carte ou jeton dont le panneau d'impressions est ouvert.
  final CardKey? open;

  /// Mémo des impressions par `oracle_id` (toutes, brutes) — la session.
  final Map<String, List<Printing>> catalogs;
  final PrintingsLoad printings;

  /// Vignettes en couleurs d'impression (FT-060) ; désactivé par défaut.
  final bool printColors;

  /// Composition `{impression → qté}` de chaque carte au chargement
  /// (FT-065), par [PreviewCard.groupId] : une carte est modifiée quand la
  /// sienne a changé.
  final Map<String, Map<CardKey, int>> originals;

  /// Dernière fusion ou dernier regroupement, annulable (FT-065).
  final PreviewUndo? undo;

  /// Mes designs (FT-077), chargés à l'ouverture de l'Aperçu.
  final DesignLibrary designs;

  /// Cadrage en cours (FT-077) ; `null` : pas de dialogue.
  final CropSession? crop;

  /// Dernier message d'erreur de Mes designs ; effacé à l'action suivante.
  final DesignNotice? notice;

  /// Langue préférée au moment de la construction (FT-079).
  final CardLanguage preferredLanguage;

  /// Lignes restées en anglais faute d'impression dans leur langue.
  final List<LanguageFallback> languageFallbacks;

  /// Liste « Restées en anglais » dépliée.
  final bool fallbacksOpen;

  /// Recherche des impressions localisées en cours (« Français 34 / 83 »).
  final LanguageProgress? languageProgress;

  /// Langues de chaque impression ouverte (FT-080), par clé d'impression ;
  /// mémo de session.
  final Map<CardKey, List<PrintLanguage>> printLanguages;

  /// Impressions dont la recherche des langues a échoué (« Réessayer »).
  final Set<CardKey> printLanguagesFailed;

  /// Impressions d'une carte dans une langue (FT-080), clé
  /// [languageKey] ; mémo de session.
  final Map<String, List<Printing>> languagePrintings;

  static String languageKey(String identity, CardLanguage language) =>
      '$identity/${language.code}';

  /// Impressions × langues dont Gatherer a l'image (FT-082), clé
  /// [sharpKey] : leur « basse déf. » n'est plus montré. Mémo de session.
  final Set<String> sharp;

  static String sharpKey(String set, String number, String lang) =>
      '${set.toLowerCase()}-$number~$lang';

  bool isSharp(String set, String number, String lang) =>
      sharp.contains(sharpKey(set, number, lang));

  /// Scans Gatherer des clés de [sharp] (FT-084) : la vue grande carte
  /// montre l'image que le PDF imprimera.
  final Map<String, Scan> scans;

  /// Tuiles retournées sur leur verso (FT-064, partagé avec la vue grande
  /// carte depuis FT-084) ; sans effet sur la decklist ni le PDF.
  final Set<CardKey> flipped;

  /// Vue grande carte ouverte (FT-084) ; `null` : fermée.
  final ZoomSession? zoom;

  /// Places des exemplaires (FT-122), par [PreviewCard.groupId] : l'art de
  /// chaque exemplaire dans l'ordre de l'éventail. Lues par [slotsOf], qui
  /// les réconcilie avec les groupes.
  final Map<String, List<CopyArt>> copySlots;

  /// Exemplaire ouvert (FT-122) ; `null` : aucun, ou une carte ouverte en
  /// entier (jeton, mobile).
  final CopyRef? openCopy;

  /// Exemplaires retournés sur leur verso (FT-122).
  final Set<CopyRef> flippedCopies;

  /// FT-124 : filtres de « Impressions » ; gardés pour les exemplaires de la
  /// carte ouverte, remis à zéro pour une autre carte.
  final ArtFilters filters;

  /// FT-134 : remplissage des planches selon le plan réel (FT-017), même
  /// quand la dernière est pleine (`free == 0`) : le pied de l'Aperçu
  /// (« 22 cartes · 3 planches · 5 emplacements libres »). `null` avant le
  /// premier calcul.
  final SheetFill? fill;

  /// FT-134 (Q3) : « Retirer du deck » est possible sauf pour la seule
  /// carte du deck (jetons non comptés) ; jamais pour un jeton.
  bool canRemoveCard(String groupId) =>
      groupOf(groupId).isNotEmpty &&
      !groupOf(groupId).any((g) => tokenFor(g.key) != null) &&
      cards.any((c) => c.groupId != groupId);

  /// FT-124 : les impressions affichées (filtrées) de la carte ouverte.
  List<ArtworkVariant>? get shownPrintings {
    final variants = openVariants;
    if (variants == null || openCard == null) return variants;
    // FT-125 : un jeton est filtré comme une carte.
    return filters.apply(variants);
  }

  /// Arts des exemplaires de [groupId] dans l'ordre de l'éventail ; vide
  /// pour une carte à 1 exemplaire (FT-122 ; FT-125 : jetons compris).
  List<CopyArt> slotsOf(String groupId) {
    final groups = groupOf(groupId);
    if (groups.isEmpty) return const [];
    final lines = copyArts(groups);
    if (lines.fold(0, (sum, l) => sum + l.qty) < 2) return const [];
    return CopySlots.reconcile(copySlots[groupId] ?? const [], lines);
  }

  /// Les arts des groupes [groups] et leur nombre d'exemplaires, dans
  /// l'ordre des groupes (deux groupes du même art s'additionnent).
  static List<CopyCount<CopyArt>> copyArts(List<PreviewCard> groups) {
    final counts = <CopyArt, int>{};
    for (final g in groups) {
      final art = CopyArt.of(g);
      counts[art] = (counts[art] ?? 0) + g.qty;
    }
    return [for (final e in counts.entries) CopyCount(e.key, e.value)];
  }

  /// Le groupe de [groupId] qui porte [art].
  PreviewCard? groupForArt(String groupId, CopyArt art) {
    for (final g in groupOf(groupId)) {
      if (CopyArt.of(g) == art) return g;
    }
    return null;
  }

  /// Nombre d'exemplaires de la carte [groupId].
  int copyTotal(String groupId) =>
      groupOf(groupId).fold(0, (sum, g) => sum + g.qty);

  /// Tous les exemplaires de [groupId] portent le même art.
  bool allCopiesSame(String groupId) => copyArts(groupOf(groupId)).length <= 1;

  bool isCopyFlipped(CopyRef ref) => flippedCopies.contains(ref);

  /// Exemplaire ouvert, si le panneau est ouvert sur l'un d'eux.
  CopyRef? get openCopyRef => open == null ? null : openCopy;

  /// FT-123 : « Déjà appliqués » — les arts des autres exemplaires de la
  /// carte ouverte, différents de celui de l'exemplaire ouvert, avec leur
  /// nombre, dans l'ordre des places.
  List<CopyCount<CopyArt>> get appliedArts {
    final ref = openCopyRef;
    final card = openCard;
    if (ref == null || card == null) return const [];
    return CopySlots.others(slotsOf(card.groupId), ref.index);
  }

  /// Tuiles agrandissables, dans l'ordre de la grille : une vignette et pas
  /// de design manquant (FT-084, ← →).
  List<CardKey> get zoomStops => [
    for (final c in cards)
      if (c.thumbnailUrl != null && c.missingDesign == null) c.key,
  ];

  /// Carte montrée par la vue en mode cartes, ou carte ouverte en mode
  /// impressions.
  PreviewCard? get zoomCard {
    final z = zoom;
    return z == null ? null : cardFor(z.card);
  }

  /// Arrêts de ← → en mode impressions : la bande, dans son ordre, sans
  /// séparateur ni design (FT-084).
  List<ArtworkVariant> get zoomPrintings {
    final card = openCard;
    final variants = openVariants;
    if (card == null || variants == null) return const [];
    // FT-123 : l'ordre du catalogue (« Impressions ») ; FT-124 : filtré ;
    // FT-125 : un jeton aussi.
    return filters.apply(variants);
  }

  /// Variante montrée par la vue en mode impressions.
  ArtworkVariant? get zoomVariant {
    final key = zoom?.variant;
    if (key == null) return null;
    for (final v in zoomPrintings) {
      if (v.key == key) return v;
    }
    return null;
  }

  /// Tuiles retombées en anglais.
  int get fallbackCount => cards.where((c) => c.fallback).length;

  bool _isToken(PreviewCard card) => tokens.any((t) => t.key == card.key);

  /// Langue du groupe ouvert (FT-080) : son suffixe, sinon la langue
  /// préférée ; `null` pour un jeton (toujours en anglais).
  CardLanguage? get openLanguage {
    final card = openCard;
    if (card == null || _isToken(card)) return null;
    return card.explicitLang ?? preferredLanguage;
  }

  /// La langue du groupe ouvert est choisie à la main (`[xx]`).
  bool get openLanguageChosen => openCard?.explicitLang != null;

  /// Langues de l'impression du groupe ouvert ; `null` tant qu'inconnues.
  List<PrintLanguage>? get openPrintLanguages {
    final card = openCard;
    final langs = card == null ? null : printLanguages[card.printKey];
    if (card == null || langs == null) return langs;
    // FT-082 : une langue que Gatherer a n'est plus en basse définition.
    return [
      for (final l in langs)
        l.lowRes && isSharp(card.set, card.number, l.language.code)
            ? PrintLanguage(l.language, lowRes: false)
            : l,
    ];
  }

  /// La recherche des langues de l'impression ouverte a échoué.
  bool get openLanguagesFailed {
    final card = openCard;
    return card != null && printLanguagesFailed.contains(card.printKey);
  }

  /// L'impression ouverte n'existe qu'en anglais (sélecteur désactivé).
  bool get openOnlyEnglish {
    final langs = openPrintLanguages;
    return langs != null && langs.every((l) => l.language == CardLanguage.en);
  }

  /// [v] existe-t-elle dans la langue du groupe ouvert ? `null` : langue
  /// anglaise, jeton, ou recherche pas (encore) faite.
  bool? inLanguage(ArtworkVariant v) {
    final lang = openLanguage;
    final oracle = openCard?.identity;
    if (lang == null || lang == CardLanguage.en || oracle == null) return null;
    final prints = languagePrintings[languageKey(oracle, lang)];
    if (prints == null) return null;
    return prints.any((p) => p.key == v.key);
  }

  /// Code de la plus récente autre impression de [card] dans sa langue
  /// voulue (« MID 122 ») ; `null` si aucune ou pas encore cherchée.
  String? alternativeFor(PreviewCard card) {
    final lang = card.explicitLang ?? preferredLanguage;
    final oracle = card.identity;
    if (lang == CardLanguage.en || oracle == null) return null;
    final prints = languagePrintings[languageKey(oracle, lang)];
    final other = prints
        ?.where((p) => p.printable && p.key != card.printKey)
        .firstOrNull;
    return other == null ? null : '${other.set.toUpperCase()} ${other.number}';
  }

  /// Designs proposés pour une carte, du plus récent au plus ancien.
  List<Design> designsFor(String? identity) => designs.forCard(identity);

  /// Nombre de l'indicateur de grille : 0 quand le groupe porte un design.
  int designCount(PreviewCard card) =>
      card.design == null ? designsFor(card.identity).length : 0;

  /// Tuiles dont l'image perso manque (FT-113 : jetons compris).
  int get missingDesignCount => [
    ...cards,
    for (final t in tokens) t.card,
  ].where((c) => c.missingDesign != null).length;

  /// La première carte, sinon le premier jeton (FT-113), dont l'image perso
  /// manque.
  PreviewCard? get firstMissingDesign =>
      cards.where((c) => c.missingDesign != null).firstOrNull ??
      tokens
          .map((t) => t.card)
          .where((c) => c.missingDesign != null)
          .firstOrNull;

  /// Exemplaires du deck ouvert qui portent [design] (FT-113 : jetons
  /// compris).
  int designUsage(Design design) => [
    ...cards,
    for (final t in tokens) t.card,
  ].where((c) => c.design?.id == design.id).fold(0, (sum, c) => sum + c.qty);

  /// Exemplaires visés par le prochain choix d'impression : FT-122, un
  /// exemplaire ouvert ne change que lui ; une carte ouverte en entier (un
  /// seul exemplaire), tout son groupe. FT-126 : plus de compteur.
  int get applyTo => openCopyRef != null ? 1 : (openCard?.qty ?? 1);

  /// Groupes de la carte [groupId], dans l'ordre de la grille ; FT-125 : ou
  /// les arts du jeton [groupId], dans l'ordre de la section.
  List<PreviewCard> groupOf(String groupId) => [
    for (final c in cards)
      if (c.groupId == groupId) c,
    for (final t in tokens)
      if (t.card.groupId == groupId) t.card,
  ];

  bool isSplit(String groupId) => groupOf(groupId).length > 1;

  int get modifiedCount {
    final seen = <String>{};
    var count = 0;
    for (final c in cards) {
      if (!seen.add(c.groupId)) continue;
      if (cardModified(c.groupId)) count++;
    }
    return count + tokens.where((t) => t.card.modified).length;
  }

  /// La carte [groupId] diffère de la decklist d'origine (FT-065 ; FT-122 :
  /// point « modifiée » de l'éventail).
  bool cardModified(String groupId) {
    final original = originals[groupId];
    final groups = groupOf(groupId);
    return original == null
        ? groups.any((g) => g.modified)
        : !_sameComposition(original, groups);
  }

  static bool _sameComposition(
    Map<CardKey, int> original,
    List<PreviewCard> groups,
  ) =>
      original.length == groups.length &&
      groups.every((g) => original[g.key] == g.qty);

  /// Exemplaires de jetons cochés.
  int get tokenCount =>
      tokens.where((t) => t.enabled).fold(0, (sum, t) => sum + t.card.qty);

  /// Cartes à produire pour les jetons cochés : paires (FT-023) selon les
  /// pins puis l'automatique en recto-verso, une par jeton en simple face.
  List<TokenPairing> get tokenPairings {
    final enabled = tokens.where((t) => t.enabled).toList();
    if (!tokenDuplex) {
      return [
        for (final t in enabled)
          TokenPairing(front: t.key, back: null, qty: t.card.qty),
      ];
    }
    return pairTokens([
      for (final t in enabled)
        PairableToken(
          key: t.key,
          qty: t.card.qty,
          kind: t.kind,
          dfc: t.card.dfc,
          creators: t.creators,
        ),
    ], pinned: tokenPins);
  }

  /// Cartes recto-verso (deux jetons) parmi les jetons cochés.
  int get tokenPairCount => tokenPairings
      .where((p) => p.back != null)
      .fold(0, (sum, p) => sum + p.qty);

  /// La carte qui représente [front] : sa paire si elle en a une, sinon son
  /// exemplaire seul ; `null` si le jeton n'est pas coché.
  TokenPairing? primaryPairing(CardKey front) {
    final own = tokenPairings.where((p) => p.front == front).toList();
    if (own.isEmpty) return null;
    return own.firstWhere((p) => p.back != null, orElse: () => own.first);
  }

  PreviewToken? tokenFor(CardKey key) {
    for (final t in tokens) {
      if (t.key == key) return t;
    }
    return null;
  }

  /// Dos possibles pour [front] : les jetons cochés, sauf lui-même et les
  /// jetons déjà double face ; le dos courant est `selected`, un jeton déjà
  /// au dos d'un autre porte le nom de ce recto.
  List<BackChoice> backChoices(CardKey front) {
    final pairings = tokenPairings;
    final current = primaryPairing(front)?.back;
    return [
      for (final t in tokens)
        if (t.enabled && t.key != front && !t.card.dfc)
          BackChoice(
            token: t,
            selected: t.key == current,
            // Le dos courant n'est pas « déjà utilisé » : il est sélectionné.
            busyWith: t.key == current
                ? null
                : switch (pairings.where((p) => p.back == t.key).firstOrNull) {
                    null => null,
                    final p => cardFor(p.front)?.name,
                  },
          ),
    ];
  }

  /// Carte ou jeton portant [key].
  PreviewCard? cardFor(CardKey key) {
    for (final c in cards) {
      if (c.key == key) return c;
    }
    for (final t in tokens) {
      if (t.key == key) return t.card;
    }
    return null;
  }

  PreviewCard? get openCard => open == null ? null : cardFor(open!);

  /// Variantes de la carte ouverte, la courante marquée.
  List<ArtworkVariant>? get openVariants {
    final card = openCard;
    final oracle = card?.identity;
    if (card == null || oracle == null) return null;
    final raw = catalogs[oracle];
    if (raw == null) return null;
    final lang = openLanguage;
    return PrintingCatalog.build(
      raw,
      current: card.variantKey,
      localized: lang == null || lang == CardLanguage.en
          ? const []
          : [
              // FT-082 : une impression que Gatherer a n'est plus en basse
              // définition.
              for (final p
                  in languagePrintings[languageKey(oracle, lang)] ??
                      const <Printing>[])
                p.lowRes && isSharp(p.set, p.number, p.lang)
                    ? p.sharpened()
                    : p,
            ],
    );
  }

  PreviewState copyWith({
    RunSummary? summary,
    bool? loading,
    int? skeletonCount,
    List<PreviewCard>? cards,
    List<PreviewToken>? tokens,
    bool? tokensLoading,
    bool? tokenDuplex,
    Map<CardKey, CardKey?>? tokenPins,
    Object? backPicker = _unset,
    bool? tokensOpen,
    ForgeWarnings? warnings,
    Object? open = _unset,
    Map<String, List<Printing>>? catalogs,
    PrintingsLoad? printings,
    bool? printColors,
    Map<String, Map<CardKey, int>>? originals,
    Object? undo = _unset,
    DesignLibrary? designs,
    Object? crop = _unset,
    Object? notice = _unset,
    CardLanguage? preferredLanguage,
    List<LanguageFallback>? languageFallbacks,
    bool? fallbacksOpen,
    Object? languageProgress = _unset,
    Map<CardKey, List<PrintLanguage>>? printLanguages,
    Set<CardKey>? printLanguagesFailed,
    Map<String, List<Printing>>? languagePrintings,
    Set<String>? sharp,
    Map<String, Scan>? scans,
    Set<CardKey>? flipped,
    Object? zoom = _unset,
    Map<String, List<CopyArt>>? copySlots,
    Object? openCopy = _unset,
    Set<CopyRef>? flippedCopies,
    ArtFilters? filters,
    Object? fill = _unset,
  }) {
    return PreviewState(
      summary: summary ?? this.summary,
      loading: loading ?? this.loading,
      skeletonCount: skeletonCount ?? this.skeletonCount,
      cards: cards ?? this.cards,
      tokens: tokens ?? this.tokens,
      tokensLoading: tokensLoading ?? this.tokensLoading,
      tokenDuplex: tokenDuplex ?? this.tokenDuplex,
      tokenPins: tokenPins ?? this.tokenPins,
      backPicker: backPicker == _unset
          ? this.backPicker
          : backPicker as CardKey?,
      tokensOpen: tokensOpen ?? this.tokensOpen,
      warnings: warnings ?? this.warnings,
      open: open == _unset ? this.open : open as CardKey?,
      catalogs: catalogs ?? this.catalogs,
      printings: printings ?? this.printings,
      printColors: printColors ?? this.printColors,
      originals: originals ?? this.originals,
      undo: undo == _unset ? this.undo : undo as PreviewUndo?,
      designs: designs ?? this.designs,
      crop: crop == _unset ? this.crop : crop as CropSession?,
      notice: notice == _unset ? this.notice : notice as DesignNotice?,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      languageFallbacks: languageFallbacks ?? this.languageFallbacks,
      fallbacksOpen: fallbacksOpen ?? this.fallbacksOpen,
      languageProgress: languageProgress == _unset
          ? this.languageProgress
          : languageProgress as LanguageProgress?,
      printLanguages: printLanguages ?? this.printLanguages,
      printLanguagesFailed: printLanguagesFailed ?? this.printLanguagesFailed,
      languagePrintings: languagePrintings ?? this.languagePrintings,
      sharp: sharp ?? this.sharp,
      scans: scans ?? this.scans,
      flipped: flipped ?? this.flipped,
      zoom: identical(zoom, _unset) ? this.zoom : zoom as ZoomSession?,
      copySlots: copySlots ?? this.copySlots,
      openCopy: identical(openCopy, _unset)
          ? this.openCopy
          : openCopy as CopyRef?,
      flippedCopies: flippedCopies ?? this.flippedCopies,
      filters: filters ?? this.filters,
      fill: fill == _unset ? this.fill : fill as SheetFill?,
    );
  }

  @override
  List<Object?> get props => [
    summary,
    loading,
    skeletonCount,
    cards,
    tokens,
    tokensLoading,
    tokenDuplex,
    tokenPins,
    backPicker,
    tokensOpen,
    warnings,
    open,
    catalogs,
    printings,
    printColors,
    originals,
    undo,
    designs,
    crop,
    notice,
    preferredLanguage,
    languageFallbacks,
    fallbacksOpen,
    languageProgress,
    printLanguages,
    printLanguagesFailed,
    languagePrintings,
    sharp,
    scans,
    flipped,
    zoom,
    copySlots,
    openCopy,
    flippedCopies,
    filters,
    fill,
  ];
}

/// Avancement de la recherche des impressions localisées (FT-079) : une
/// requête Scryfall par impression × langue.
class LanguageProgress extends Equatable {
  const LanguageProgress({
    required this.language,
    required this.done,
    required this.total,
  });

  final CardLanguage language;
  final int done;
  final int total;

  @override
  List<Object?> get props => [language, done, total];
}

enum PreviewUndoKind {
  merged,
  designImported,
  designApplied,
  languageApplied,

  /// FT-122 : « Appliquer aux N exemplaires » ou « Aux N ».
  appliedToAll,

  /// FT-134 : « Retirer du deck » (« Nadier’s Nightblade retirée du
  /// deck »).
  removed,
}

/// Fusion ou regroupement annulable (FT-065) : de quoi écrire le message
/// (« Groupes fusionnés : 7 × BLB 262 ») et l'état à rétablir.
class PreviewUndo extends Equatable {
  const PreviewUndo({
    required this.kind,
    required this.name,
    required this.qty,
    required this.code,
    required this.previousText,
    required this.previous,
    this.fallbacks = 0,
    this.language,
    this.previousLanguage,
  });

  final PreviewUndoKind kind;

  /// FT-079 : cartes restées en anglais, langue appliquée, langue préférée
  /// à rétablir.
  final int fallbacks;
  final CardLanguage? language;
  final CardLanguage? previousLanguage;
  final String name;
  final int qty;
  final String code;

  /// Decklist et Aperçu d'avant l'action.
  final String previousText;
  final PreviewState previous;

  @override
  List<Object?> get props => [
    kind,
    name,
    qty,
    code,
    previousText,
    previous,
    fallbacks,
    language,
    previousLanguage,
  ];
}

/// Carte d'exemple de l'onglet Rendu (FT-060).
sealed class RenderSampleState extends Equatable {
  const RenderSampleState();

  @override
  List<Object?> get props => const [];
}

/// Pas de decklist, ou decklist modifiée depuis la dernière résolution.
class RenderSampleNone extends RenderSampleState {
  const RenderSampleNone();
}

class RenderSampleLoading extends RenderSampleState {
  const RenderSampleLoading();
}

class RenderSampleReady extends RenderSampleState {
  const RenderSampleReady(this.sample);

  final RenderSample sample;

  @override
  List<Object?> get props => [sample];
}

/// Aucune carte retenue, ou Scryfall en échec.
class RenderSampleFailed extends RenderSampleState {
  const RenderSampleFailed(this.reason);

  final String reason;

  @override
  List<Object?> get props => [reason];
}

/// Planche couleur (FT-060) : suite du dernier appui, comme la planche de
/// calibrage (FT-057).
sealed class ColorSheetStatus extends Equatable {
  const ColorSheetStatus();

  @override
  List<Object?> get props => const [];
}

class ColorSheetRunning extends ColorSheetStatus {
  const ColorSheetRunning({this.upscaling = false, this.scales = '×2, ×4'});

  /// FT-061 : la carte d'exemple passe par le moteur (×2 puis ×4).
  final bool upscaling;

  /// FT-067 : facteurs calculés, pour la légende (`×2` seul sur A3).
  final String scales;

  @override
  List<Object?> get props => [upscaling, scales];
}

class ColorSheetReady extends ColorSheetStatus {
  const ColorSheetReady(this.path);

  final String path;

  @override
  List<Object?> get props => [path];
}

class ColorSheetFailed extends ColorSheetStatus {
  const ColorSheetFailed(this.reason);

  final String reason;

  @override
  List<Object?> get props => [reason];
}

/// Planche de calibrage (FT-057) : suite du dernier appui sur le bouton.
/// `null` tant qu'il n'a jamais été pressé.
sealed class CalibrationStatus extends Equatable {
  const CalibrationStatus();

  @override
  List<Object?> get props => const [];
}

/// Le PDF s'écrit.
class CalibrationRunning extends CalibrationStatus {
  const CalibrationRunning();
}

/// Écrit à [path], puis ouvert (desktop) ou partagé (mobile).
class CalibrationReady extends CalibrationStatus {
  const CalibrationReady(this.path);

  final String path;

  @override
  List<Object?> get props => [path];
}

/// Écriture impossible : rien n'a été ouvert ni partagé.
class CalibrationFailed extends CalibrationStatus {
  const CalibrationFailed(this.reason);

  final String reason;

  @override
  List<Object?> get props => [reason];
}

/// FT-137 (ED6c) : perso supprimée, gardée le temps du toast « Annuler »,
/// avec sa place dans la liste.
class LayoutUndo extends Equatable {
  const LayoutUndo({required this.layout, required this.index});

  final CustomLayout layout;
  final int index;

  @override
  List<Object?> get props => [layout, index];
}

/// FT-137 L3 (H5) : suite de « Exporter le fichier de coupe (.studio3) ».
enum CutFileNotice { saved, failed }

class ForgeState extends Equatable {
  const ForgeState({
    required this.settings,
    this.phase = ForgePhase.idle,
    this.input = const NoDecklist(),
    this.engine = const EngineDetecting(),
    this.cache,
    this.settingsOpen = false,
    this.summary,
    this.steps = const [],
    this.outcome,
    this.warnings = const ForgeWarnings(),
    this.failure,
    this.preview,
    this.calibration,
    this.renderSample = const RenderSampleNone(),
    this.colorSheet,
    this.run = const RunProgress(),
    this.changedArtworks = 0,
    this.deckImport,
    this.importNotice,
    this.deckExport,
    this.deckTransfer = false,
    this.collapsed = const {},
    this.layoutEditor,
    this.layoutUndo,
    this.cutFileNotice,
  });

  /// FT-137 L3 : toast après l'export du fichier de coupe ; `null` : aucun.
  final CutFileNotice? cutFileNotice;

  /// FT-137 : identifiant de la perso ouverte dans l'éditeur plein écran
  /// (desktop, web large) ; `null` : éditeur fermé.
  final String? layoutEditor;

  /// FT-137 : perso supprimée, en attente du toast « Annuler ».
  final LayoutUndo? layoutUndo;

  /// FT-123 : catégories repliées du panneau ; retenues jusqu'à la
  /// fermeture de l'app, jamais enregistrées.
  final Set<ArtCategory> collapsed;

  /// FT-121 : export et import d'un deck `.zip` disponibles (desktop, web) ;
  /// sans eux (mobile), « Copier la decklist » reste un bouton.
  final bool deckTransfer;

  /// FT-121 : import d'un deck `.zip` en cours ou refusé, à l'accueil.
  final DeckImportStatus? deckImport;

  /// FT-121 : bandeau de l'Aperçu après un import réussi.
  final DeckImportNotice? importNotice;

  /// FT-121 : export du deck (en cours, fait, refusé).
  final DeckExportStatus? deckExport;

  /// Artworks changés à l'Aperçu d'où la forge est partie (FT-097) ; 0
  /// depuis le Repos.
  final int changedArtworks;

  /// Avancement du run en cours (FT-096) ; vide hors run.
  final RunProgress run;

  final ForgePhase phase;
  final DecklistInput input;
  final ForgeSettings settings;
  final EngineStatus engine;
  final CacheStats? cache;
  final bool settingsOpen;
  final RunSummary? summary;
  final List<StepProgress> steps;
  final ForgeOutcome? outcome;
  final ForgeWarnings warnings;
  final ForgeFailure? failure;

  /// Non nul en phase `preview`.
  final PreviewState? preview;

  /// Planche de calibrage (FT-057) ; `null` tant qu'aucune n'a été demandée.
  final CalibrationStatus? calibration;

  /// Carte d'exemple de l'onglet Rendu (FT-060).
  final RenderSampleState renderSample;

  /// Planche couleur (FT-060) ; `null` tant qu'aucune n'a été demandée.
  final ColorSheetStatus? colorSheet;

  bool get hasDecklist => (input.text ?? '').trim().isNotEmpty;

  /// « Forger » : decklist non vide, pas de run en cours, et le moteur
  /// d'upscale prêt ou « Continuer sans upscale » accepté.
  bool get canForge =>
      hasDecklist &&
      phase != ForgePhase.running &&
      (engine is EngineReady || settings.skipUpscale);

  /// FT-129 : le logo de la barre ramène à l'accueil — en Aperçu (hors
  /// grande carte et cadrage) et à Terminé ; jamais à l'accueil ni pendant
  /// un run.
  bool get canGoHome => switch (phase) {
    ForgePhase.preview => preview?.zoom == null && preview?.crop == null,
    ForgePhase.done => true,
    ForgePhase.idle || ForgePhase.failed || ForgePhase.running => false,
  };

  ForgeState copyWith({
    ForgePhase? phase,
    DecklistInput? input,
    ForgeSettings? settings,
    EngineStatus? engine,
    Object? cache = _unset,
    bool? settingsOpen,
    Object? summary = _unset,
    List<StepProgress>? steps,
    Object? outcome = _unset,
    ForgeWarnings? warnings,
    Object? failure = _unset,
    Object? preview = _unset,
    Object? calibration = _unset,
    RenderSampleState? renderSample,
    Object? colorSheet = _unset,
    RunProgress? run,
    int? changedArtworks,
    Object? deckImport = _unset,
    Object? importNotice = _unset,
    Object? deckExport = _unset,
    Set<ArtCategory>? collapsed,
    Object? layoutEditor = _unset,
    Object? layoutUndo = _unset,
    Object? cutFileNotice = _unset,
  }) {
    return ForgeState(
      cutFileNotice: cutFileNotice == _unset
          ? this.cutFileNotice
          : cutFileNotice as CutFileNotice?,
      layoutEditor: layoutEditor == _unset
          ? this.layoutEditor
          : layoutEditor as String?,
      layoutUndo: layoutUndo == _unset
          ? this.layoutUndo
          : layoutUndo as LayoutUndo?,
      collapsed: collapsed ?? this.collapsed,
      deckImport: deckImport == _unset
          ? this.deckImport
          : deckImport as DeckImportStatus?,
      importNotice: importNotice == _unset
          ? this.importNotice
          : importNotice as DeckImportNotice?,
      deckExport: deckExport == _unset
          ? this.deckExport
          : deckExport as DeckExportStatus?,
      deckTransfer: deckTransfer,
      run: run ?? this.run,
      changedArtworks: changedArtworks ?? this.changedArtworks,
      phase: phase ?? this.phase,
      input: input ?? this.input,
      settings: settings ?? this.settings,
      engine: engine ?? this.engine,
      cache: cache == _unset ? this.cache : cache as CacheStats?,
      settingsOpen: settingsOpen ?? this.settingsOpen,
      summary: summary == _unset ? this.summary : summary as RunSummary?,
      steps: steps ?? this.steps,
      outcome: outcome == _unset ? this.outcome : outcome as ForgeOutcome?,
      warnings: warnings ?? this.warnings,
      failure: failure == _unset ? this.failure : failure as ForgeFailure?,
      preview: preview == _unset ? this.preview : preview as PreviewState?,
      calibration: calibration == _unset
          ? this.calibration
          : calibration as CalibrationStatus?,
      renderSample: renderSample ?? this.renderSample,
      colorSheet: colorSheet == _unset
          ? this.colorSheet
          : colorSheet as ColorSheetStatus?,
    );
  }

  @override
  List<Object?> get props => [
    phase,
    input,
    settings,
    engine,
    cache,
    settingsOpen,
    summary,
    steps,
    outcome,
    warnings,
    failure,
    preview,
    calibration,
    renderSample,
    colorSheet,
    run,
    changedArtworks,
    deckImport,
    importNotice,
    deckExport,
    deckTransfer,
    collapsed,
    layoutEditor,
    layoutUndo,
    cutFileNotice,
  ];
}
