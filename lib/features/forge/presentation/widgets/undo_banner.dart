import 'dart:async';

import 'package:flutter/material.dart';

import '../cubit/forge_state.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_text.dart';

/// Message d'une fusion ou d'un regroupement (FT-065, maquette I) : fond
/// `tip`, h 40, radius 8, « Annuler » ; se retire après [duration], une
/// nouvelle action relance le délai. Partagé desktop / mobile.
class UndoBanner extends StatefulWidget {
  const UndoBanner({
    super.key,
    required this.undo,
    required this.onUndo,
    required this.onDismiss,
    required this.undoKey,
    this.duration = const Duration(seconds: 6),
    this.onSecondary,
    this.secondaryKey,
  });

  /// FT-079 : « Voir » avant « Annuler » (résumé d'un changement de langue).
  final VoidCallback? onSecondary;
  final Key? secondaryKey;

  final PreviewUndo undo;
  final VoidCallback onUndo;
  final VoidCallback onDismiss;
  final Key undoKey;
  final Duration duration;

  @override
  State<UndoBanner> createState() => _UndoBannerState();
}

class _UndoBannerState extends State<UndoBanner> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _arm();
  }

  @override
  void didUpdateWidget(UndoBanner old) {
    super.didUpdateWidget(old);
    if (old.undo != widget.undo) _arm();
  }

  void _arm() {
    _timer?.cancel();
    _timer = Timer(widget.duration, widget.onDismiss);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      height: 40,
      padding: const EdgeInsets.only(left: 16, right: 8),
      decoration: BoxDecoration(
        color: c.tip,
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40191E25),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          Flexible(
            child: Text(
              undoMessage(widget.undo),
              overflow: TextOverflow.ellipsis,
              style: ForgeText.ui(13, color: c.tipFg),
            ),
          ),
          if (widget.onSecondary case final onSecondary?)
            TextButton(
              key: widget.secondaryKey,
              onPressed: onSecondary,
              style: TextButton.styleFrom(
                foregroundColor: c.tipFg,
                minimumSize: const Size(0, 28),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: Text(
                seeLabel,
                style: ForgeText.ui(
                  13,
                  color: c.tipFg,
                  weight: FontWeight.w600,
                ),
              ),
            ),
          TextButton(
            key: widget.undoKey,
            onPressed: widget.onUndo,
            style: TextButton.styleFrom(
              foregroundColor: c.tipFg,
              minimumSize: const Size(0, 28),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            child: Text(
              undoLabel,
              style: ForgeText.ui(13, color: c.tipFg, weight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
