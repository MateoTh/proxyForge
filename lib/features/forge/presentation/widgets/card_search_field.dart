import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../l10n/app_strings.dart';
import '../../domain/models/card_suggestion.dart';
import '../cubit/forge_cubit.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'card_search_list.dart';
import 'card_search_preview.dart';
import 'card_tile.dart' show ThumbnailImage;
import 'undo_banner.dart';

/// Ce que l'accueil fait de la recherche (FT-140), branché sur le Cubit.
class CardSearchActions {
  const CardSearchActions({
    required this.onOpen,
    required this.onClose,
    required this.onQuery,
    required this.onRetry,
    required this.onAdd,
    required this.onImage,
    required this.onUndo,
    required this.onDismiss,
  });

  CardSearchActions.of(ForgeCubit cubit)
    : this(
        onOpen: cubit.openCardSearch,
        onClose: cubit.closeCardSearch,
        onQuery: cubit.searchCards,
        onRetry: cubit.retryCardSearch,
        onAdd: cubit.addCard,
        onImage: cubit.cardSearchImage,
        onUndo: cubit.undoCardAdded,
        onDismiss: cubit.dismissCardAdded,
      );

  final VoidCallback onOpen;
  final VoidCallback onClose;
  final ValueChanged<String> onQuery;
  final VoidCallback onRetry;
  final ValueChanged<CardSuggestion> onAdd;

  /// L'image grande d'une carte qui n'en porte pas l'adresse.
  final Future<Uri?> Function(CardSuggestion card) onImage;
  final VoidCallback onUndo;
  final VoidCallback onDismiss;

  /// Le message de la carte ajoutée ; `null` : aucun.
  Widget? banner(BuildContext context, CardAdded? added) => added == null
      ? null
      : Center(
          child: UndoBanner(
            message: AppStrings.of(context).cardAddedMessage(
              added.name,
              added: added.added,
              copies: added.copies,
            ),
            undoKey: ForgeKeys.cardSearchUndo,
            onUndo: onUndo,
            onDismiss: onDismiss,
          ),
        );
}

/// Le bloc Decklist de l'accueil et sa recherche (FT-140, RC1 à RC13) :
/// [builder] place le champ dans le bloc, la liste s'ouvre par-dessus la
/// page, sur la largeur du bloc, à [listTop] de son haut.
class CardSearchBlock extends StatefulWidget {
  const CardSearchBlock({
    super.key,
    required this.search,
    required this.actions,
    required this.deck,
    required this.thumbnailImage,
    required this.listTop,
    required this.builder,
    this.phone = false,
    this.focusNode,
  });

  final CardSearchState search;
  final CardSearchActions actions;

  /// La decklist, pour « dans le deck · 4 ».
  final String deck;
  final ThumbnailImage thumbnailImage;
  final double listTop;
  final Widget Function(BuildContext context, Widget field) builder;

  /// Téléphone et web étroit : champ de 40, lignes de 52, sans rappel des
  /// touches.
  final bool phone;
  final FocusNode? focusNode;

  @override
  State<CardSearchBlock> createState() => _CardSearchBlockState();
}

class _CardSearchBlockState extends State<CardSearchBlock>
    with WidgetsBindingObserver {
  late final _controller = TextEditingController(text: widget.search.query);
  late final _ownFocus = FocusNode();
  late FocusNode _focus = widget.focusNode ?? _ownFocus;
  final _portal = OverlayPortalController();

  /// La ligne en cours : la première, puis celle des flèches ou de la souris.
  int _current = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _focus.addListener(_onFocus);
    // Toujours montée ; vide quand la liste est fermée.
    _portal.show();
  }

  @override
  void didUpdateWidget(CardSearchBlock old) {
    super.didUpdateWidget(old);
    final focus = widget.focusNode ?? _ownFocus;
    if (focus != _focus) {
      _focus.removeListener(_onFocus);
      _focus = focus..addListener(_onFocus);
    }
    if (widget.search.query != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.search.query,
        selection: TextSelection.collapsed(offset: widget.search.query.length),
      );
    }
    if (widget.search.cards != old.search.cards) _current = 0;
  }

  /// Le clavier du téléphone monte ou descend : la place de la liste change.
  @override
  void didChangeMetrics() => setState(() {});

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _focus.removeListener(_onFocus);
    _ownFocus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (!mounted) return;
    if (_focus.hasFocus) {
      widget.actions.onOpen();
    } else {
      widget.actions.onClose();
    }
    setState(() {});
  }

  void _add(CardSuggestion card) {
    widget.actions.onAdd(card);
    _focus.requestFocus();
  }

  void _submit() {
    final cards = widget.search.cards;
    if (widget.search.open && _current < cards.length) {
      _add(cards[_current]);
    } else if (widget.phone) {
      // Rien à ajouter : la touche « Terminé » ferme le clavier.
      _focus.unfocus();
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    // Une saisie en cours de composition garde ses touches.
    if (event is KeyUpEvent ||
        !widget.search.open ||
        _controller.value.composing.isValid) {
      return KeyEventResult.ignored;
    }
    final step = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowDown => 1,
      LogicalKeyboardKey.arrowUp => -1,
      _ => 0,
    };
    final count = widget.search.cards.length;
    if (step != 0 && count > 0) {
      setState(() => _current = (_current + step).clamp(0, count - 1));
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      widget.actions.onClose();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) => OverlayPortal.overlayChildLayoutBuilder(
    controller: _portal,
    overlayChildBuilder: _list,
    child: widget.builder(context, _field(context)),
  );

  Widget _field(BuildContext context) {
    final c = ForgeColors.of(context);
    final strings = AppStrings.of(context);
    return TapRegion(
      groupId: this,
      onTapOutside: (_) => widget.actions.onClose(),
      child: TextFieldTapRegion(
        child: Container(
          key: ForgeKeys.cardSearchBox,
          height: widget.phone ? 40 : 28,
          padding: const EdgeInsets.only(left: 12),
          decoration: BoxDecoration(
            color: c.bg,
            border: Border.all(color: _focus.hasFocus ? c.fg1 : c.bd),
          ),
          child: Row(
            spacing: 6,
            children: [
              Icon(ForgeIcons.search, size: 14, color: c.fg3),
              Expanded(
                child: Focus(
                  canRequestFocus: false,
                  skipTraversal: true,
                  onKeyEvent: _onKey,
                  child: Semantics(
                    label: strings.cardSearchLabel,
                    child: TextField(
                      key: ForgeKeys.cardSearchField,
                      controller: _controller,
                      focusNode: _focus,
                      autocorrect: false,
                      enableSuggestions: false,
                      textInputAction: TextInputAction.done,
                      // Le bloc se place lui-même (téléphone).
                      scrollPadding: EdgeInsets.zero,
                      style: ForgeText.ui(ForgeSize.body, color: c.fg1),
                      decoration: InputDecoration.collapsed(
                        hintText: strings.cardSearchHint,
                        hintStyle: ForgeText.ui(ForgeSize.body, color: c.fg3),
                      ),
                      onTap: () {
                        if (!widget.search.open &&
                            widget.search.query.isNotEmpty) {
                          widget.actions.onOpen();
                        }
                      },
                      onChanged: widget.actions.onQuery,
                      // Entrée garde le curseur dans le champ.
                      onEditingComplete: () {},
                      onSubmitted: (_) => _submit(),
                    ),
                  ),
                ),
              ),
              if (widget.search.query.isNotEmpty)
                Semantics(
                  button: true,
                  label: strings.webClearLabel,
                  child: InkWell(
                    key: ForgeKeys.cardSearchClear,
                    canRequestFocus: false,
                    onTap: () {
                      widget.actions.onQuery('');
                      _focus.requestFocus();
                    },
                    child: SizedBox(
                      width: widget.phone ? 40 : 34,
                      height: double.infinity,
                      child: Icon(ForgeIcons.x, size: 14, color: c.fg3),
                    ),
                  ),
                )
              else
                const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }

  Widget _list(BuildContext context, OverlayChildLayoutInfo info) {
    if (!widget.search.open) return const SizedBox.shrink();
    final origin = MatrixUtils.transformPoint(
      info.childPaintTransform,
      Offset.zero,
    );
    final top = origin.dy + widget.listTop;
    // La page a déjà retiré le clavier de sa hauteur : il se lit à la vue.
    final view = View.of(context);
    final keyboard = view.viewInsets.bottom / view.devicePixelRatio;
    final room = info.overlaySize.height - keyboard - top - 8;
    final maxHeight = room < CardSearchList.minHeight
        ? CardSearchList.minHeight
        : room;
    final list = Positioned(
      left: origin.dx,
      top: top,
      width: info.childSize.width,
      child: TapRegion(
        groupId: this,
        child: TextFieldTapRegion(
          child: CardSearchList(
            search: widget.search,
            deck: widget.deck,
            thumbnailImage: widget.thumbnailImage,
            maxHeight: maxHeight,
            current: _current,
            onCurrent: (i) => setState(() => _current = i),
            onAdd: _add,
            onRetry: widget.actions.onRetry,
            phone: widget.phone,
          ),
        ),
      ),
    );
    final cards = widget.search.cards;
    if (widget.phone || _current >= cards.length) return list;
    final place = CardSearchPreview.placeBeside(
      left: origin.dx + info.childSize.width,
      bottom: top + math.min(maxHeight, CardSearchList.fullHeight),
      page: info.overlaySize,
    );
    if (place == null) return list;
    return Positioned.fill(
      child: Stack(
        children: [
          list,
          Positioned.fromRect(
            rect: place,
            child: CardSearchPreview(
              card: cards[_current],
              thumbnailImage: widget.thumbnailImage,
              imageOf: widget.actions.onImage,
            ),
          ),
        ],
      ),
    );
  }
}
