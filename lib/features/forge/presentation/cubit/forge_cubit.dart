import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/art_filters.dart';
import '../../domain/card_split.dart';
import '../../domain/copy_slots.dart';
import '../../domain/crop_frame.dart';
import '../../domain/design_binding.dart';
import '../../domain/design_library.dart';
import '../../domain/language_binding.dart';
import '../../domain/ports/card_search.dart';
import '../../domain/ports/scan_source.dart';
import '../../domain/print_languages.dart';
import '../../domain/models/card_language.dart';
import '../../domain/models/custom_layout.dart';
import '../../domain/models/layout_source.dart';
import '../../domain/studio3_writer.dart';
import '../../domain/models/display_language.dart';
import '../../domain/models/design.dart';
import '../../domain/color_correction.dart';
import '../../domain/game/deck_normalizer.dart';
import '../../domain/game/deck_parser.dart';
import '../../domain/game/game.dart';
import '../../domain/game/game_catalog.dart';
import '../../domain/game/game_id.dart';
import '../../domain/ports/card_localizer.dart';
import '../../domain/models/related_part.dart';
import '../../domain/deck_addition.dart';
import '../../domain/decklist_rewriter.dart';
import '../../domain/models/card_suggestion.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/name_prefix.dart';
import '../../domain/models/forge_failure.dart';
import '../../domain/models/forge_settings.dart';
import '../../domain/models/card_face.dart';
import '../../domain/models/print_plan.dart';
import '../../domain/models/render_sample.dart';
import '../../domain/output_path.dart';
import '../../domain/print_planner.dart';
import '../../domain/deck_copies.dart';
import '../../domain/sample_upscaler.dart';
import '../../domain/models/print_settings.dart';
import '../../domain/models/printing.dart';
import '../../domain/models/resolved_card.dart';
import '../../domain/models/source_error.dart';
import '../../domain/models/engine_status.dart';
import '../../domain/pipeline/forge_event.dart';
import '../../domain/pipeline/forge_request.dart';
import '../../domain/deck_archive/deck_archive.dart';
import '../../domain/deck_archive/deck_import.dart';
import '../../domain/ports/deck_transfer.dart';
import '../../domain/ports/design_store.dart';
import '../../domain/ports/settings_store.dart';
import '../../domain/ports/back_image_store.dart';
import '../../domain/ports/cache_inspector.dart';
import '../../domain/ports/card_resolver.dart';
import '../../domain/ports/file_revealer.dart';
import '../../domain/ports/forge_pipeline.dart';
import '../../domain/mpc/mpc_art.dart';
import '../../domain/mpc/mpc_binding.dart';
import '../../domain/mpc/mpc_filters.dart';
import '../../domain/mpc/mpc_image.dart';
import '../../domain/mpc/mpc_notation.dart';
import '../../domain/ports/illustration_blender.dart';
import '../../domain/ports/mpc_catalog.dart';
import '../../domain/ports/image_cache.dart';
import '../../domain/ports/pdf_writer.dart';
import '../../domain/ports/pickers.dart';
import '../../domain/ports/printings_gateway.dart';
import '../../domain/ports/sharer.dart';
import '../../domain/ports/engine_locator.dart';
import '../../domain/token_pairer.dart';
import '../../domain/token_section.dart';
import '../../../../l10n/app_strings.dart';
import '../../../../l10n/app_strings_fr.dart';
import '../formats.dart';
import 'forge_state.dart';

part 'parts/home_flow.dart';
part 'parts/search_ops.dart';
part 'parts/run_flow.dart';
part 'parts/settings_ops.dart';
part 'parts/render_ops.dart';
part 'parts/preview_ops.dart';
part 'parts/token_ops.dart';
part 'parts/printing_ops.dart';
part 'parts/art_choice_ops.dart';
part 'parts/mpc_ops.dart';
part 'parts/zoom_ops.dart';
part 'parts/design_ops.dart';
part 'parts/deck_transfer_ops.dart';
part 'parts/layout_ops.dart';

/// Modèles retenus par défaut, dans l'ordre de préférence, s'ils sont
/// Modèle retenu par défaut s'il est proposé par le moteur (FT-031).
const String _preferredModel = 'realesrgan-x4plus';

/// Dépendances, état partagé et couture interne de [ForgeCubit] : ce que
/// ses blocs (`parts/`) se partagent. Rien d'autre n'en hérite.
abstract class _ForgeCubitBase extends Cubit<ForgeState> {
  _ForgeCubitBase({
    required this._pipeline,
    required this._engineLocator,
    required this._cacheInspector,
    required this._fileRevealer,
    required this._decklistPicker,
    required this._pathPicker,
    required this._game,
    this._games,
    required this._backImageStore,
    required this._pdfWriter,
    required this._imageCache,
    required this._sampleUpscaler,
    required ForgeSettings initialSettings,
    this._sharer,
    this._illustrationBlender,
    this._designStore,
    this._settingsStore,
    this._now = DateTime.now,
    this._deckCodec,
    this._deckSaver,
    this._appVersion = '',
    this._cutFileTemplate,
  }) : super(
         ForgeState(
           settings: initialSettings,
           deckTransfer: _deckCodec != null && _deckSaver != null,
         ),
       );

  /// FT-130 : textes des détails d'étape (« 19 lignes, 23 cartes »), dans
  /// la langue affichée ; la racine de l'app la pose, français par défaut.
  AppStrings strings = const AppStringsFr();

  /// FT-121 : écriture / lecture d'un deck en ZIP ; `null` : pas d'export
  /// ni d'import (mobile, anciens tests).
  final DeckArchiveCodec? _deckCodec;

  /// FT-121 : enregistrement (desktop) ou téléchargement (web).
  final DeckFileSaver? _deckSaver;

  /// FT-121 : version de l'app écrite dans le manifeste.
  final String _appVersion;

  /// FT-137 L3 : lit le gabarit `.studio3` embarqué ; `null` : pas d'export
  /// du fichier de coupe (téléphone, anciens tests).
  final Future<Uint8List> Function()? _cutFileTemplate;

  /// Horloge du temps restant (FT-109), injectable pour les tests.
  final DateTime Function() _now;

  /// Le jeu forgé (EN-006) : résolveur, impressions, jetons, langues,
  /// format. Le Cubit ne connaît que cette interface. FT-114 : il change
  /// avec le sélecteur de l'accueil ([selectGame]).
  Game _game;

  /// Les jeux du sélecteur (FT-114) ; `null` : le seul [_game].
  final GameCatalog? _games;

  Game get game => _game;

  /// Jeux proposés par le sélecteur, dans l'ordre de [GameId].
  List<GameId> get games => _games?.available ?? [_game.id];

  /// Le parseur de chaque jeu (FT-114 AC-7, liste d'un autre jeu).
  Map<GameId, DeckParser> get parsers => {
    for (final id in games)
      id: id == _game.id ? _game.parser : _games!.of(id).parser,
  };

  /// Passe au jeu [id] s'il est au catalogue ; faux sinon.
  bool _switchTo(GameId id) {
    if (id == _game.id) return true;
    final catalog = _games;
    if (catalog == null || !catalog.available.contains(id)) return false;
    _game = catalog.of(id);
    _lastResolve = null;
    return true;
  }

  CardResolver get _cardResolver => _game.resolver;

  PrintingsGateway get _printingsGateway => _game.printings;

  DeckParser get _parser => _game.parser;

  /// Impressions localisées (FT-079) ; `null` : l'Aperçu reste en anglais.
  CardLocalizer? get _languageLocalizer => _game.localizer;

  /// Dernière résolution anglaise de l'Aperçu (FT-079) : le changement de
  /// langue préférée la réutilise sans refaire `/cards/collection`.
  ResolveResult? _lastResolve;

  /// Réglages persistés (EN-004) ; `null` : rien n'est enregistré.
  final SettingsStore? _settingsStore;

  /// Écrit les réglages à chaque changement (EN-004), sans jamais échouer.
  @override
  void onChange(Change<ForgeState> change) {
    super.onChange(change);
    final store = _settingsStore;
    final next = change.nextState.settings;
    if (store == null || next == change.currentState.settings) return;
    unawaited(store.save(next).catchError((Object _) {}));
  }

  /// Mes designs (FT-077) ; `null` : pas de bibliothèque (tests anciens).
  final DesignStore? _designStore;

  /// Feuille de partage (EN-001, mobile) ; `null` sur desktop.
  final Sharer? _sharer;

  final ForgePipeline _pipeline;

  final EngineLocator _engineLocator;

  final CacheInspector _cacheInspector;

  final FileRevealer _fileRevealer;

  final DecklistPicker _decklistPicker;

  final PathPicker _pathPicker;

  final BackImageStore _backImageStore;

  /// FT-057 : la planche de calibrage ne passe pas par le pipeline — pas de
  /// decklist, pas de réseau, pas d'image. Le Cubit l'écrit lui-même.
  final PdfWriter _pdfWriter;

  /// FT-060 : image brute de la carte d'exemple, pour la planche couleur.
  final ImageCache _imageCache;

  /// FT-061 : upscales ×2 et ×4 de la carte d'exemple (planche 3 × 3).
  final SampleUpscaler _sampleUpscaler;

  /// FT-063 : mélange de l'illustration de la carte d'exemple (planche).
  final IllustrationBlender? _illustrationBlender;

  StreamSubscription<ForgeEvent>? _run;

  /// Sorties encore attendues du run en cours (FT-011).
  /// Decklist dont la carte d'exemple est chargée ou en cours (FT-060).
  DecklistInput? _sampleInput;

  /// FT-060 : toute nouvelle decklist oublie la carte d'exemple de l'ancienne.
  @override
  void emit(ForgeState state) {
    if (state.input != this.state.input &&
        state.renderSample is! RenderSampleNone) {
      _sampleInput = null;
      state = state.copyWith(renderSample: const RenderSampleNone());
    }
    super.emit(_withZoomKept(_withMpcSection(_withSearchKept(state))));
  }

  /// FT-140 : la recherche ne survit ni au changement de jeu ni au départ de
  /// l'accueil ; la carte ajoutée, à aucune autre modification de la
  /// decklist : « Annuler » n'efface jamais ce qui vient d'être tapé.
  ForgeState _withSearchKept(ForgeState next) {
    final before = state;
    final away =
        next.settings.game != before.settings.game ||
        (next.phase != ForgePhase.idle && next.phase != ForgePhase.failed);
    if (away && next.cardSearch != const CardSearchState()) {
      next = next.copyWith(cardSearch: const CardSearchState());
    }
    if (away) _forgetSearch();
    final stale =
        next.input != before.input &&
        identical(next.cardAdded, before.cardAdded);
    return next.cardAdded != null && (away || stale)
        ? next.copyWith(cardAdded: null)
        : next;
  }

  /// FT-138 : la section MPC Autofill suit la carte ouverte — repliée pour
  /// une autre carte, gardée d'un exemplaire à l'autre, absente panneau
  /// fermé. Une recherche dont la carte n'est plus ouverte est abandonnée.
  ForgeState _withMpcSection(ForgeState next) {
    final before = state.preview;
    final p = next.preview;
    final was = before?.mpc;
    final card = p?.openCard;
    final MpcSection? section;
    if (_game.mpc == null || card == null) {
      section = null;
    } else if (before?.openCard?.groupId == card.groupId) {
      section = p!.mpc ?? const MpcSection();
    } else {
      section = const MpcSection();
    }
    if (was?.load == MpcLoad.loading &&
        (section == null || section == const MpcSection())) {
      _game.mpc?.catalog.abandon();
    }
    if (p == null || p.mpc == section) return next;
    return next.copyWith(preview: p.copyWith(mpc: section));
  }

  @override
  Future<void> close() async {
    _forgetSearch();
    await _run?.cancel();
    return super.close();
  }

  // Couture interne : ce qu'un bloc appelle dans un autre. Chaque membre
  // est écrit par le mixin de son domaine.
  Future<void> _checkCardScans();

  void _forgetSearch();

  void _emitPreview(PreviewState p);

  void _emitTokens(PreviewState p);

  bool _isToken(PreviewState p, CardKey key);

  Future<List<Design>> _loadDesigns();

  Future<void> _loadLanguagePrintings(String oracle, CardLanguage language);

  Future<void> _loadOpenLanguages();

  Future<void> _loadTokens(
    ResolveResult result, {
    required bool hasSection,
    required Map<String, Set<CardKey>> creators,
  });

  ForgeFailure _mapSourceError(SourceError e);

  Future<void> _openGroup(CardKey key, {CopyRef? copy, bool keepUndo = false});

  (List<PreviewCard>, Map<String, List<CopyArt>>) _placeCopies(
    PreviewState p,
    PreviewCard card,
    List<PreviewCard> groups, {
    required CardKey? open,
    List<CopyArt>? slots,
  });

  Future<bool> _rebuildCards({
    required CardLanguage preferred,
    bool reresolve = false,
  });

  Set<CardKey> _cardLineKeys(List<PreviewCard> groups);

  Future<void> _refreshCache();

  void _replaceToken(
    PreviewState p,
    CardKey from,
    PreviewCard updated, {
    int? count,
  });

  void _setPrint(PrintSettings print);

  void _setSettings(ForgeSettings settings);

  List<PreviewCard> _sharpCards(List<PreviewCard> cards);

  PreviewState _withFill(PreviewState p, [ForgeSettings? settings]);

  void _writeGroups(
    PreviewState p,
    PreviewCard card,
    List<PreviewCard> groups, {
    required CardKey? open,
    PreviewUndo? undo,
    List<CopyArt>? slots,
  });

  void _writeTokenGroups(
    PreviewState p,
    PreviewCard card,
    List<PreviewCard> groups, {
    required CardKey? open,
    List<CopyArt>? slots,
  });

  void closePreview();

  Future<void> importDesign(String path);

  void keepPrinting(CardKey key);

  Future<void> loadArchive({required String name, required Uint8List bytes});

  void loadFile({required String name, required String text});

  Future<void> openCard(CardKey key);

  Future<void> openPreview({bool tokens = false});

  void selectGame(GameId id);

  void selectVariant(ArtworkVariant variant);
  void applyMpc(MpcImage image);
}

/// FT-084 : la vue grande carte et les tuiles retournées ne survivent pas
/// à la disparition de leur carte (nouvelle impression, langue, fusion).
ForgeState _withZoomKept(ForgeState state) {
  final p = state.preview;
  if (p == null || (p.zoom == null && p.flipped.isEmpty)) return state;
  final flippable = {
    for (final c in p.cards)
      if (c.dfc && c.backThumbnailUrl != null) c.key,
  };
  final flipped = p.flipped.intersection(flippable);
  final z = p.zoom;
  final keep = switch (z?.mode) {
    null => true,
    ZoomMode.cards => p.zoomStops.contains(z!.card),
    ZoomMode.printings => p.open == z!.card && p.zoomVariant != null,
    ZoomMode.mpc => p.open == z!.card && p.zoomMpc != null,
  };
  if (keep && flipped.length == p.flipped.length) return state;
  return state.copyWith(
    preview: p.copyWith(flipped: flipped, zoom: keep ? z : null),
  );
}

/// Pilote l'écran unique. Délègue tout le travail aux ports ; ne contient
/// aucune règle de pipeline — il **projette** les `ForgeEvent` en état UI.
///
/// Le code est réparti par domaine dans `parts/` (EN-008) : un mixin par bloc,
/// même API publique, même état.
class ForgeCubit extends _ForgeCubitBase
    with
        _HomeFlow,
        _SearchOps,
        _RunFlow,
        _SettingsOps,
        _RenderOps,
        _PreviewOps,
        _TokenOps,
        _PrintingOps,
        _ArtChoiceOps,
        _MpcOps,
        _ZoomOps,
        _DesignOps,
        _DeckTransferOps,
        _LayoutOps {
  ForgeCubit({
    required super.pipeline,
    required super.engineLocator,
    required super.cacheInspector,
    required super.fileRevealer,
    required super.decklistPicker,
    required super.pathPicker,
    required super.game,
    super.games,
    required super.backImageStore,
    required super.pdfWriter,
    required super.imageCache,
    required super.sampleUpscaler,
    required super.initialSettings,
    super.sharer,
    super.illustrationBlender,
    super.designStore,
    super.settingsStore,
    super.now,
    super.deckCodec,
    super.deckSaver,
    super.appVersion,
    super.cutFileTemplate,
  });
}

/// Une impression × langue à vérifier sur Gatherer (FT-082).
typedef _ScanAsk = ({
  String set,
  String number,
  String lang,
  String name,
  String? printedName,
  bool twoSided,
  bool lowRes,
});
