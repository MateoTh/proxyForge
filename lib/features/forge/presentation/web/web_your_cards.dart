import 'dart:async';

import 'package:flutter/material.dart';

import '../../domain/decklist_parser.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/models/print_settings.dart';
import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_text.dart';
import '../widgets/card_tile.dart';
import 'web_card_tile.dart';
import 'web_formats.dart';
import 'web_hero.dart';

/// FT-089 : « Vos cartes » (A3 ; bande compacte de l'accueil téléphone).
///
/// Rythme des requêtes vers `api.scryfall.com` :
/// - la mosaïque et son compte suivent le texte [debounce] après la dernière
///   modification ; une decklist qui apparaît sur un champ vide est prise
///   aussitôt (c'est la création du widget) ;
/// - les tuiles demandent leur image l'une après l'autre, à [stagger]
///   d'intervalle ; une URL déjà demandée est servie par le cache ;
/// - une ligne sans extension ne demande rien (fond dessiné avec le nom).
class WebYourCards extends StatefulWidget {
  const WebYourCards({
    super.key,
    required this.text,
    required this.print,
    required this.thumbnailImage,
    this.onSeeAll,
    this.compact = false,
  });

  final String text;
  final PrintSettings print;
  final ThumbnailImage thumbnailImage;

  /// « Tout voir » ; `null` : désactivé (aucune carte reconnue).
  final VoidCallback? onSeeAll;

  /// Bande mobile de 5 vignettes, sans pages ni « Tout voir ».
  final bool compact;

  static const Duration debounce = Duration(milliseconds: 500);
  static const Duration stagger = Duration(milliseconds: 120);

  @override
  State<WebYourCards> createState() => _WebYourCardsState();
}

class _WebYourCardsState extends State<WebYourCards> {
  static const _parser = DecklistParser();

  late String _shown = widget.text;
  late List<DeckEntry> _entries;
  late int _cards;
  final Set<Uri> _allowed = {};
  Timer? _debounce;
  Timer? _stagger;

  int get _max => widget.compact ? 5 : 8;

  @override
  void initState() {
    super.initState();
    _apply();
  }

  @override
  void didUpdateWidget(WebYourCards old) {
    super.didUpdateWidget(old);
    if (widget.text != old.text) {
      _debounce?.cancel();
      if (old.text.trim().isEmpty) {
        _shown = widget.text;
        _apply();
      } else {
        _debounce = Timer(WebYourCards.debounce, () {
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
    final parsed = _parser.parse(_shown);
    _cards = parsed.entries.fold(0, (sum, e) => sum + e.qty);
    _entries = webMosaicEntries(parsed, _max);
    // Une minuterie en cours tient le rythme : la prochaine URL attend son
    // tour, même si la decklist vient de changer.
    if (_stagger?.isActive ?? false) return;
    if (!_grantNext()) return;
    // Après chaque URL accordée, 120 ms avant la suivante ; la minuterie
    // s'arrête au premier tour où il n'y a plus rien à demander.
    _stagger = Timer.periodic(WebYourCards.stagger, (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (!_grantNext()) timer.cancel();
      });
    });
  }

  /// Accorde la prochaine URL pas encore demandée ; faux s'il n'y en a plus.
  bool _grantNext() {
    for (final e in _entries) {
      final url = webEntryImageUrl(e);
      if (url != null && _allowed.add(url)) return true;
    }
    return false;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _stagger?.cancel();
    super.dispose();
  }

  Widget _tile(DeckEntry e, {double radius = 8, double nameSize = 11}) {
    final url = webEntryImageUrl(e);
    final allowed = url != null && _allowed.contains(url);
    return WebCardTile(
      name: e.name,
      image: allowed ? widget.thumbnailImage(url) : null,
      // Reflet en attendant son tour, puis pendant le téléchargement.
      loading: url != null,
      qty: e.qty,
      radius: radius,
      nameSize: nameSize,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final meta = webCardsMeta(_cards, widget.print, pages: !widget.compact);
    if (widget.compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            children: [
              Text(
                webYourCardsMobileTitle,
                style: ForgeText.ui(
                  13,
                  color: c.fg3,
                  weight: FontWeight.w600,
                ).copyWith(letterSpacing: 0.05 * 13),
              ),
              const Spacer(),
              Text(meta, style: ForgeText.mono(12, color: c.fg3)),
            ],
          ),
          SizedBox(
            height: 87,
            child: ListView(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (final (i, e) in _entries.indexed)
                  Padding(
                    padding: EdgeInsets.only(left: i == 0 ? 0 : 8),
                    child: SizedBox(
                      width: 62,
                      child: _tile(e, radius: 6, nameSize: 7),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    }
    return WebHeroBackground(
      radius: BorderRadius.circular(20),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c.hl),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                spacing: 10,
                children: [
                  Text(
                    webYourCardsTitle,
                    style: ForgeText.ui(
                      15,
                      color: c.fg1,
                      weight: FontWeight.w600,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ForgeText.mono(12, color: c.fg3),
                    ),
                  ),
                  TextButton(
                    key: ForgeKeys.webSeeAll,
                    onPressed: widget.onSeeAll,
                    style: TextButton.styleFrom(
                      foregroundColor: c.prt,
                      disabledForegroundColor: c.fg4,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: const Size(0, 28),
                      textStyle: ForgeText.ui(
                        13,
                        color: c.prt,
                        weight: FontWeight.w500,
                      ),
                    ),
                    child: const Text(webSeeAllLabel),
                  ),
                ],
              ),
              GridView.count(
                crossAxisCount: 4,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 63 / 88,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                children: [for (final e in _entries) _tile(e)],
              ),
              Text.rich(
                TextSpan(
                  text: webYourCardsNoteLead,
                  children: [
                    TextSpan(
                      text: webYourCardsNoteStrong,
                      style: ForgeText.ui(
                        13,
                        color: c.fg2,
                        weight: FontWeight.w600,
                        height: 1.45,
                      ),
                    ),
                    const TextSpan(text: webYourCardsNoteTail),
                  ],
                ),
                style: ForgeText.ui(13, color: c.fg2, height: 1.45),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
