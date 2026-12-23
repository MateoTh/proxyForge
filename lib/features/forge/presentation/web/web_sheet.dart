import '../../../../l10n/app_strings.dart';

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/decklist_parser.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/models/print_settings.dart';
import '../../domain/print_planner.dart';
import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_text.dart';
import '../widgets/card_tile.dart';
import '../widgets/sheet_view.dart';
import 'web_formats.dart';
import '../../domain/game/deck_parser.dart';
import '../../domain/game/game_id.dart';
import '../game_copy.dart';
import '../widgets/game_scope.dart';
import '../../domain/game/card_format.dart';
import '../widgets/card_format_scope.dart';

/// La planche de l'accueil web (FT-105, W1 à W4 et W8) : une vraie page du
/// PDF dans le format de découpe en cours, slug au-dessus. Vide ou avec
/// l'exemple, elle montre les cartes de `webShowcaseSheet` (CDN) ; sinon les
/// cartes de la decklist, quantités dépliées, une page au plus.
///
/// Rythme des requêtes vers `api.scryfall.com` (FT-089) :
/// - la planche suit le texte [debounce] après la dernière modification ;
///   une decklist qui apparaît sur un champ vide est prise aussitôt ;
/// - les cellules demandent leur image l'une après l'autre, à [stagger]
///   d'intervalle ; une URL déjà demandée est servie par le cache ;
/// - une ligne sans extension, ou dont l'extension ne donne pas d'image,
///   prend la première impression de la carte, comme l'Aperçu
///   ([firstPrintings], un appel par lot de noms nouveaux) ; en attendant, la
///   place porte le nom de la carte ;
/// - FT-138 : une ligne `[mpc: …]` montre son image, celle qui s'imprimera,
///   là où le jeu a le catalogue. Le magasin de vignettes en tient le rythme ;
///   en panne, la place garde le nom, jamais un autre art.
class WebSheet extends StatefulWidget {
  const WebSheet({
    super.key,
    this.sheetKey = ForgeKeys.webSheet,
    required this.text,
    required this.print,
    required this.thumbnailImage,
    required this.maxWidth,
    required this.maxHeight,
    this.slug = true,
    this.firstPrintings,
  });

  /// Image de la première impression de chaque nom (`ForgeCubit`).
  final Future<Map<String, Uri>> Function(Set<String> names)? firstPrintings;

  /// Clé de la colonne (slug et feuille), sous `ExcludeSemantics`.
  final Key sheetKey;

  final String text;
  final PrintSettings print;
  final ThumbnailImage thumbnailImage;

  /// Place de la feuille (sans le slug).
  final double maxWidth;
  final double maxHeight;

  /// Téléphone : la feuille seule, sans slug.
  final bool slug;

  /// Slug et espacement au-dessus de la feuille.
  static const double slugRoom = 17 + 10;

  static const Duration debounce = Duration(milliseconds: 500);
  static const Duration stagger = Duration(milliseconds: 120);

  @override
  State<WebSheet> createState() => _WebSheetState();
}

/// Une cellule : le nom (place dessinée) et son image, s'il y en a une.
typedef _Cell = ({String name, Uri? image, bool paced});

class _WebSheetState extends State<WebSheet> {
  /// FT-114 : le jeu, son parseur, son exemple et sa vitrine, lus dans
  /// [GameScope] ; un changement de jeu repart de zéro.
  GameId? _game;
  DeckParser _parser = const DecklistParser();
  String _example = webExampleDecklist;
  bool _mpc = false;

  late String _shown = widget.text;
  List<DeckEntry> _entries = const [];
  List<_Cell> _cells = const [];
  final Set<Uri> _allowed = {};

  /// Premières impressions déjà reçues, noms déjà demandés, URL d'extension
  /// qui n'ont rien donné.
  final Map<String, Uri> _byName = {};
  final Set<String> _asked = {};
  final Set<Uri> _broken = {};
  Timer? _debounce;
  Timer? _stagger;

  /// FT-118 : la carte du jeu ; Magic tant que la portée n'est pas lue.
  CardFormat _format = CardFormat.magic;

  int get _perPage =>
      PrintPlanner.gridFor(widget.print, format: _format).perPage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = GameScope.maybeOf(context);
    final game = scope?.game ?? GameId.magic;
    final format = CardFormatScope.of(context);
    final resized = format != _format;
    _format = format;
    final mpc = scope?.mpc ?? false;
    final changed = mpc != _mpc;
    _mpc = mpc;
    if (game == _game) {
      // FT-118 : même jeu, autre carte : la planche se recompte.
      if (resized || changed) _apply();
      return;
    }
    _game = game;
    _parser = scope?.parser ?? const DecklistParser();
    _example = gameCopy(game).exampleDecklist;
    _byName.clear();
    _asked.clear();
    _broken.clear();
    _apply();
  }

  @override
  void didUpdateWidget(WebSheet old) {
    super.didUpdateWidget(old);
    if (widget.print != old.print) _apply();
    if (widget.text != old.text) {
      _debounce?.cancel();
      if (old.text.trim().isEmpty) {
        _shown = widget.text;
        _apply();
      } else {
        _debounce = Timer(WebSheet.debounce, () {
          if (!mounted) return;
          setState(() {
            _shown = widget.text;
            _apply();
          });
        });
      }
    }
  }

  void _apply() {
    final n = _perPage;
    final text = _shown.trim();
    final entries = text.isEmpty || _shown == _example
        ? const <DeckEntry>[]
        : _parser.parse(_shown).entries;
    _entries = entries;
    if (entries.isEmpty) {
      final showcase = showcaseFor(_game ?? GameId.magic);
      _cells = [
        for (var i = 0; i < n; i++)
          (
            // EN-007 : sans planche d'exemple, des places neutres.
            name: showcase.isEmpty ? '' : showcase[i % showcase.length].name,
            image: showcase.isEmpty
                ? null
                : showcase[i % showcase.length].image,
            paced: false,
          ),
      ];
      return;
    }
    _cells = _build();
    _ask();
    // Une minuterie en cours tient le rythme : la prochaine URL attend son
    // tour, même si la decklist vient de changer.
    if (_stagger?.isActive ?? false) return;
    if (!_grantNext()) return;
    _stagger = Timer.periodic(WebSheet.stagger, (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (!_grantNext()) timer.cancel();
      });
    });
  }

  List<_Cell> _build() => [
    for (final e in _entries)
      for (var q = 0; q < e.qty; q++) _cellFor(e),
  ].take(_perPage).toList();

  _Cell _cellFor(DeckEntry e) {
    // Un design sur la même ligne prime sur l'image MPC.
    if (e.mpc case final art? when _mpc && e.design == null) {
      return (name: e.name, image: art.thumbnailUrl, paced: false);
    }
    // Les URL par extension et numéro sont celles de Scryfall (Magic) ;
    // ailleurs, la première impression du nom.
    final url = _game == GameId.magic ? webEntryImageUrl(e) : null;
    if (url != null && !_broken.contains(url)) {
      return (name: e.name, image: url, paced: true);
    }
    // Image du CDN de Scryfall : pas de rythme à tenir.
    return (name: e.name, image: _byName[e.name], paced: false);
  }

  /// Demande, en un appel, la première impression des noms qui n'ont pas
  /// d'image et n'ont pas encore été demandés.
  void _ask() {
    final load = widget.firstPrintings;
    if (load == null) return;
    final names = {
      for (final cell in _cells)
        if (!cell.paced && cell.image == null && !_asked.contains(cell.name))
          cell.name,
    };
    if (names.isEmpty) return;
    _asked.addAll(names);
    load(names).then((found) {
      if (!mounted || found.isEmpty) return;
      setState(() {
        _byName.addAll(found);
        if (_entries.isNotEmpty) _cells = _build();
      });
    });
  }

  /// Une image d'extension qui n'a rien donné : la cellule passe à la
  /// première impression.
  void _brokenUrl(Uri url) {
    if (!_broken.add(url)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _entries.isEmpty) return;
      setState(() => _cells = _build());
      _ask();
    });
  }

  /// Accorde la prochaine URL pas encore demandée ; faux s'il n'y en a plus.
  bool _grantNext() {
    for (final cell in _cells) {
      final url = cell.image;
      if (cell.paced && url != null && _allowed.add(url)) return true;
    }
    return false;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _stagger?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final print = widget.print;
    final grid = PrintPlanner.gridFor(print, format: _format);
    // FT-111 : sans plafond d'échelle, la feuille remplit sa place.
    final k = math.min(
      widget.maxWidth / grid.pageWidth,
      widget.maxHeight / grid.pageHeight,
    );
    final size = Size(grid.pageWidth * k, grid.pageHeight * k);
    final dpr = MediaQuery.devicePixelRatioOf(context);

    Widget cell(int i, _Cell cell, Rect rect) {
      final url = cell.image;
      final allowed = url != null && (!cell.paced || _allowed.contains(url));
      final drawn = ColoredBox(
        color: c.sf2,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              cell.name,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
            ),
          ),
        ),
      );
      return Positioned.fromRect(
        key: ForgeKeys.webSheetCell(i),
        rect: rect,
        child: allowed
            ? Image(
                image: ResizeImage.resizeIfNeeded(
                  (rect.width * dpr).ceil(),
                  null,
                  widget.thumbnailImage(url),
                ),
                fit: BoxFit.cover,
                gaplessPlayback: true,
                frameBuilder: (context, child, frame, sync) =>
                    frame == null && !sync ? drawn : child,
                errorBuilder: (context, error, stack) {
                  if (cell.paced) _brokenUrl(url);
                  return drawn;
                },
              )
            : drawn,
      );
    }

    // FT-137 (ED8) : les emplacements vides d'une perso sont sautés.
    final cells = <Widget>[];
    final rects = sheetCardRects(grid);
    for (var i = 0; i < rects.length && i < _cells.length; i++) {
      final r = rects[i];
      cells.add(
        cell(
          i,
          _cells[i],
          Rect.fromLTWH(r.x * k, r.y * k, r.width * k, r.height * k),
        ),
      );
    }

    final sheet = SizedBox.fromSize(
      size: size,
      child: Stack(
        children: [
          Positioned.fill(
            child: SheetView(
              print: print,
              maxWidth: size.width,
              maxHeight: size.height,
            ),
          ),
          ...cells,
        ],
      ),
    );
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Column(
          key: widget.sheetKey,
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            if (widget.slug)
              Text(
                AppStrings.of(context).webSheetSlug(print, format: _format),
                key: ForgeKeys.webSheetSlug,
                softWrap: false,
                style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
              ),
            sheet,
          ],
        ),
      ),
    );
  }
}
