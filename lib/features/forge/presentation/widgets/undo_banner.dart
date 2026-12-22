import '../../../../l10n/app_strings.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_motion.dart';
import '../theme/forge_shadow.dart';
import '../theme/forge_text.dart';

/// Message d'une fusion ou d'un regroupement (FT-065, maquette I) : fond
/// `tip`, h 40, rayon 0 et ombre Forge (FT-091), « Annuler » ; se retire après [duration], une
/// nouvelle action relance le délai. Partagé desktop / mobile.
/// FT-128 (MA8) : un filet d'accent de 3 px, en bas, se vide de droite à
/// gauche pendant le délai (linéaire, à durée réelle même quand le système
/// coupe les animations) ; l'entrée et la sortie sont dans `ToastPresence`.
class UndoBanner extends StatefulWidget {
  const UndoBanner({
    super.key,
    this.undo,
    this.message,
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

  final PreviewUndo? undo;

  /// FT-137 (ED6c) : message tout fait, à la place de celui de [undo].
  final String? message;
  final VoidCallback onUndo;
  final VoidCallback onDismiss;
  final Key undoKey;
  final Duration duration;

  @override
  State<UndoBanner> createState() => _UndoBannerState();
}

class _UndoBannerState extends State<UndoBanner>
    with SingleTickerProviderStateMixin {
  Timer? _timer;
  late final AnimationController _countdown = ForgeMotion.controller(
    vsync: this,
    duration: widget.duration,
  );

  @override
  void initState() {
    super.initState();
    _arm();
  }

  @override
  void didUpdateWidget(UndoBanner old) {
    super.didUpdateWidget(old);
    if (old.undo != widget.undo || old.message != widget.message) _arm();
  }

  void _arm() {
    _timer?.cancel();
    _timer = Timer(widget.duration, widget.onDismiss);
    _countdown.duration = widget.duration;
    _countdown.forward(from: 0);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _countdown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final banner = Container(
      height: 40,
      padding: const EdgeInsets.only(left: 16, right: 8),
      decoration: BoxDecoration(
        color: c.tip,
        boxShadow: ForgeShadow.ofColors(ForgeColors.of(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          Flexible(
            child: Text(
              widget.message ??
                  AppStrings.of(context).undoMessage(widget.undo!),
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
                AppStrings.of(context).seeLabel,
                style: ForgeText.ui(
                  13,
                  color: c.tipFg,
                  weight: FontWeight.w700,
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
              shape: const RoundedRectangleBorder(),
            ),
            child: Text(
              AppStrings.of(context).undoLabel,
              style: ForgeText.ui(13, color: c.tipFg, weight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    return Stack(
      children: [
        banner,
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 3,
          child: AnimatedBuilder(
            animation: _countdown,
            builder: (context, child) => Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                key: ForgeKeys.undoFilet,
                widthFactor: 1 - _countdown.value,
                // Toute la hauteur du filet (3 px) : l'Align la relâche.
                heightFactor: 1,
                child: child,
              ),
            ),
            child: ColoredBox(color: c.pr),
          ),
        ),
      ],
    );
  }
}
