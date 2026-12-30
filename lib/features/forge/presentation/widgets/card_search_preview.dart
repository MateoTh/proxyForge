import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/models/card_suggestion.dart';
import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_radius.dart';
import '../theme/forge_shadow.dart';
import 'card_tile.dart' show ThumbnailImage;
import 'card_zoom_view.dart';

/// La carte de la ligne en cours, en grand à côté de la liste (FT-140,
/// RC14) : l'image de la vue grande carte, sans action. Elle ne prend aucun
/// clic. Rien tant qu'il n'y a ni vignette ni image.
class CardSearchPreview extends StatefulWidget {
  const CardSearchPreview({
    super.key,
    required this.card,
    required this.thumbnailImage,
    required this.imageOf,
  });

  final CardSuggestion card;
  final ThumbnailImage thumbnailImage;

  /// L'image d'une carte qui n'en porte pas l'adresse.
  final Future<Uri?> Function(CardSuggestion card) imageOf;

  /// Temps passé sur une carte avant de télécharger son image : parcourir
  /// vite la liste ne télécharge rien. Plus long quand l'adresse elle-même
  /// se demande (Yugipedia, une requête par seconde).
  static const Duration delay = Duration(milliseconds: 150);
  static const Duration askDelay = Duration(milliseconds: 600);

  static const double _gap = 12;
  static const double _margin = 8;
  static const double _minWidth = 200;
  static const double _ratio =
      CardZoomView.imageHeight / CardZoomView.imageWidth;

  /// La place de la carte dans [page], à droite de [left], posée sur
  /// [bottom] ; `null` : trop peu pour lire.
  static Rect? placeBeside({
    required double left,
    required double bottom,
    required Size page,
  }) {
    final x = left + _gap;
    final width = [
      CardZoomView.imageWidth,
      page.width - _margin - x,
      (page.height - 2 * _margin) / _ratio,
    ].reduce(math.min);
    if (width < _minWidth) return null;
    final height = width * _ratio;
    return Rect.fromLTWH(
      x,
      math.max(_margin, math.min(bottom, page.height - _margin) - height),
      width,
      height,
    );
  }

  @override
  State<CardSearchPreview> createState() => _CardSearchPreviewState();
}

class _CardSearchPreviewState extends State<CardSearchPreview> {
  Timer? _timer;
  Uri? _image;
  bool _failed = false;

  /// Les images déjà montrées : elles reviennent sans attente.
  final Map<CardSuggestion, Uri> _seen = {};

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(CardSearchPreview old) {
    super.didUpdateWidget(old);
    if (old.card != widget.card) _start();
  }

  void _start() {
    _timer?.cancel();
    _failed = false;
    final card = widget.card;
    final known = card.imageUrl;
    _image = _seen[card] ?? (known == card.thumbnailUrl ? known : null);
    if (_image != null) return;
    _timer = known == null
        ? Timer(CardSearchPreview.askDelay, () => unawaited(_ask(card)))
        : Timer(CardSearchPreview.delay, () => setState(() => _image = known));
  }

  Future<void> _ask(CardSuggestion card) async {
    final image = await widget.imageOf(card);
    if (!mounted || widget.card != card || image == null) return;
    setState(() => _image = image);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final card = widget.card;
    final image = _image;
    // Sans vignette, un échec ne laisserait qu'un cadre vide.
    if (card.thumbnailUrl == null && (image == null || _failed)) {
      return const SizedBox.shrink();
    }
    final c = ForgeColors.of(context);
    return IgnorePointer(
      child: ExcludeSemantics(
        child: FittedBox(
          key: ForgeKeys.cardSearchPreview,
          child: DecoratedBox(
            decoration: BoxDecoration(
              // Avant la vignette, la planche ne se voit pas à travers.
              color: c.sf2,
              borderRadius: BorderRadius.circular(ForgeRadius.card),
              boxShadow: ForgeShadow.ofColors(c),
            ),
            child: ZoomImage(
              image: image,
              thumbnail: card.thumbnailUrl,
              thumbnailImage: widget.thumbnailImage,
              lowRes: null,
              pending: image == null && card.imageUrl != null,
              onDecoded: (url, _) => _seen[card] = url,
              onFailed: () => setState(() => _failed = true),
            ),
          ),
        ),
      ),
    );
  }
}
