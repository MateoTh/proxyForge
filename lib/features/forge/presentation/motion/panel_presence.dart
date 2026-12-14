import 'package:flutter/widgets.dart';

import '../forge_keys.dart';
import '../theme/forge_motion.dart';

/// FT-128 (MA2) : le panneau du bas (desktop) ou la feuille du bas
/// (téléphone) monte à l'ouverture et descend à la fermeture.
///
/// - Ouverture : le panneau est dans l'arbre et actif tout de suite ; il
///   monte de toute sa hauteur après [lead] (le contour d'accent de
///   l'exemplaire, 50 ms), en [duration].
/// - Fermeture : il descend en [duration], figé (le dernier panneau
///   construit) et sans pointeur, puis sort de l'arbre.
/// - Rouvert pendant sa descente : il remonte tout de suite, sans [lead].
/// - Premier affichage déjà ouvert : pas d'animation.
/// - Moins de mouvement : fondu de 100 ms, sans déplacement.
///
/// [scrim] (téléphone) : voile derrière la feuille, non animé, sans
/// pointeur dès le début de la fermeture.
class PanelPresence extends StatefulWidget {
  const PanelPresence({
    super.key,
    required this.panel,
    required this.duration,
    this.lead = Duration.zero,
    this.scrim,
  });

  /// `null` : fermé.
  final Widget? panel;
  final Duration duration;
  final Duration lead;
  final Widget? scrim;

  @override
  State<PanelPresence> createState() => _PanelPresenceState();
}

class _PanelPresenceState extends State<PanelPresence>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = ForgeMotion.controller(
    vsync: this,
    duration: widget.duration,
    value: widget.panel == null ? 0 : 1,
  );
  late Animation<double> _progress = _curve(Duration.zero);

  /// Le panneau montré : le dernier construit, gardé pendant la descente.
  late Widget? _shown = widget.panel;
  bool _closing = false;

  Animation<double> _curve(Duration lead) {
    final total = lead + widget.duration;
    final start = total == Duration.zero
        ? 0.0
        : lead.inMicroseconds / total.inMicroseconds;
    return CurvedAnimation(
      parent: _controller,
      curve: Interval(start, 1, curve: ForgeMotion.curve),
      reverseCurve: ForgeMotion.curve.flipped,
    );
  }

  @override
  void initState() {
    super.initState();
    // Descendu (valeur 0, sans attendre l'image d'après où Flutter déclare
    // l'animation finie), le panneau sort de l'arbre.
    _controller.addListener(() {
      if (_controller.value == 0 && _closing) {
        setState(() {
          _closing = false;
          _shown = null;
        });
      }
    });
  }

  @override
  void didUpdateWidget(PanelPresence old) {
    super.didUpdateWidget(old);
    final panel = widget.panel;
    final reduced = ForgeMotion.reducedOf(context);
    final fade = ForgeMotion.reduced;
    if (panel != null) {
      _shown = panel;
      if (old.panel != null && !_closing) return;
      final reopening = _closing;
      _closing = false;
      if (reduced) {
        _controller.duration = fade;
        _progress = _curve(Duration.zero);
      } else if (reopening) {
        _controller.duration = widget.duration;
        _progress = _curve(Duration.zero);
      } else {
        _controller.duration = widget.lead + widget.duration;
        _progress = _curve(widget.lead);
      }
      _controller.forward();
      return;
    }
    if (old.panel == null || _closing) return;
    _closing = true;
    _controller.reverseDuration = reduced ? fade : widget.duration;
    _progress = _curve(Duration.zero);
    _controller.reverse();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    if (shown == null) return const SizedBox.shrink();
    final reduced = ForgeMotion.reducedOf(context);
    final panel = IgnorePointer(
      ignoring: _closing,
      child: AnimatedBuilder(
        animation: _progress,
        builder: (context, child) {
          final v = _progress.value;
          return Opacity(
            key: ForgeKeys.panelFade,
            opacity: reduced ? v.clamp(0.0, 1.0) : 1,
            child: FractionalTranslation(
              key: ForgeKeys.panelSlide,
              translation: Offset(0, reduced ? 0 : 1 - v),
              child: child,
            ),
          );
        },
        child: shown,
      ),
    );
    final scrim = widget.scrim;
    if (scrim == null) return panel;
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            key: ForgeKeys.panelScrim,
            ignoring: _closing,
            child: scrim,
          ),
        ),
        Positioned(left: 0, right: 0, bottom: 0, child: panel),
      ],
    );
  }
}
