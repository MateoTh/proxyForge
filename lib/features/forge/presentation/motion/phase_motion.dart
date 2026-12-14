import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../cubit/forge_state.dart';
import '../theme/forge_motion.dart';

/// FT-128 (MA13) : changement d'étape. Quand la phase change, l'écran
/// sortant part de 16 px en s'effaçant (200 ms) et l'entrant arrive de
/// 16 px en apparaissant (200 ms, décalé de 100 ms), courbe commune.
///
/// - Sens (P6) : en avant dans le flux (Accueil → Aperçu → En cours →
///   Terminé), le sortant part vers la gauche et l'entrant vient de la
///   droite ; en arrière (« Retour », « Annuler », « Nouvelle decklist »),
///   l'inverse. Accueil ↔ Accueil en erreur : même écran, pas de
///   transition.
/// - Seule la partie posée dans un [PhaseSlide] glisse (le corps) ; le
///   reste de l'écran (sa barre, son pied) s'efface ou apparaît en place.
///   La barre de la page est hors de [PhaseMotion] : elle ne bouge pas.
/// - L'entrant est dans l'arbre, actif et lisible dès la première image.
/// - Le sortant (R4) est le dernier widget construit pour l'ancienne phase,
///   gardé tel quel (son état, son défilement) : il ne relit rien de l'état
///   courant, ignore le pointeur et le focus, sort de la sémantique et des
///   `find` usuels ([PhaseLayer]), puis quitte l'arbre à la fin.
/// - Moins de mouvement : fondu enchaîné de 100 ms, sans glissement.
class PhaseMotion extends StatefulWidget {
  const PhaseMotion({super.key, required this.phase, required this.child});

  final ForgePhase phase;
  final Widget child;

  /// L'opacité d'un écran (sortant ou entrant).
  static const Key fadeKey = Key('forge.phase.fade');

  /// Le glissement de la partie qui bouge d'un écran.
  static const Key slideKey = Key('forge.phase.slide');

  /// Le contenu de la page desktop : gardé d'une phase à l'autre, même
  /// quand un décor apparaît avant lui dans la même pile.
  static const Key hostKey = Key('forge.phase.host');

  /// Place d'une phase dans le flux (P6) ; l'accueil en erreur est
  /// l'accueil.
  static int rankOf(ForgePhase phase) => switch (phase) {
    ForgePhase.idle || ForgePhase.failed => 0,
    ForgePhase.preview => 1,
    ForgePhase.running => 2,
    ForgePhase.done => 3,
  };

  @override
  State<PhaseMotion> createState() => _PhaseMotionState();
}

class _PhaseMotionState extends State<PhaseMotion>
    with SingleTickerProviderStateMixin {
  // Au repos : valeur 1 (l'entrant en place, pas de sortant).
  late final AnimationController _controller = ForgeMotion.controller(
    vsync: this,
    duration: _total,
    value: 1,
  );

  /// L'entrant finit le dernier (300 ms) ; le sortant finit à stepOut.
  static final Duration _total = ForgeMotion.stepInDelay + ForgeMotion.stepIn;

  /// Numéro de l'écran courant : sa clé, gardée quand il devient sortant
  /// (son état est conservé).
  int _serial = 0;
  Widget? _exiting;
  int _exitingSerial = -1;

  /// 1 en avant, −1 en arrière.
  double _sign = 1;
  bool _reduced = false;

  @override
  void initState() {
    super.initState();
    // Fini (valeur 1, sans attendre l'image d'après) : le sortant quitte
    // l'arbre.
    _controller.addListener(() {
      if (_controller.value == 1 && _exiting != null) {
        setState(() => _exiting = null);
      }
    });
  }

  @override
  void didUpdateWidget(PhaseMotion old) {
    super.didUpdateWidget(old);
    final from = PhaseMotion.rankOf(old.phase);
    final to = PhaseMotion.rankOf(widget.phase);
    if (from == to) return;
    // Le sortant : l'écran tel qu'il était dessiné (un sortant plus ancien
    // encore là est retiré).
    _exiting = old.child;
    _exitingSerial = _serial;
    _serial++;
    _sign = to > from ? 1 : -1;
    _reduced = ForgeMotion.reducedOf(context);
    _controller.duration = _reduced ? ForgeMotion.reduced : _total;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _ms(double value) =>
      value * _controller.duration!.inMicroseconds / 1000;

  double _part(double t, Duration start, Duration length) =>
      ForgeMotion.curve.transform(
        ((t - start.inMicroseconds / 1000) / (length.inMicroseconds / 1000))
            .clamp(0.0, 1.0),
      );

  /// Opacité et glissement d'un écran à la valeur [v] du contrôleur.
  (double, double) _frame(double v, {required bool exiting}) {
    final t = _ms(v);
    if (_reduced) {
      final p = _part(t, Duration.zero, ForgeMotion.reduced);
      return (exiting ? 1 - p : p, 0);
    }
    const d = ForgeMotion.stepOffset;
    if (exiting) {
      final p = _part(t, Duration.zero, ForgeMotion.stepOut);
      return (1 - p, -_sign * d * p);
    }
    final p = _part(t, ForgeMotion.stepInDelay, ForgeMotion.stepIn);
    return (p, _sign * d * (1 - p));
  }

  Widget _layer(int serial, Widget child, {required bool exiting}) {
    // Même suite de widgets pour l'entrant et le sortant : quand l'écran
    // courant devient sortant, il garde son état (seuls les drapeaux
    // changent).
    return KeyedSubtree(
      key: ValueKey<int>(serial),
      child: PhaseLayer(
        exiting: exiting,
        child: ExcludeSemantics(
          excluding: exiting,
          child: IgnorePointer(
            ignoring: exiting,
            child: ExcludeFocus(
              excluding: exiting,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  final (opacity, dx) = _frame(
                    _controller.value,
                    exiting: exiting,
                  );
                  return Opacity(
                    key: PhaseMotion.fadeKey,
                    opacity: opacity,
                    // Lisible dès la première image.
                    alwaysIncludeSemantics: true,
                    child: _PhaseScope(dx: dx, child: child!),
                  );
                },
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final exiting = _exiting;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        if (exiting != null) _layer(_exitingSerial, exiting, exiting: true),
        _layer(_serial, widget.child, exiting: false),
      ],
    );
  }
}

/// Le glissement en cours d'un écran, pour ses [PhaseSlide].
class _PhaseScope extends InheritedWidget {
  const _PhaseScope({required this.dx, required super.child});

  final double dx;

  @override
  bool updateShouldNotify(_PhaseScope old) => dx != old.dx;
}

/// Un écran dans [PhaseMotion] ; [exiting] pour celui qui sort. Le sortant
/// est invisible des `find` usuels (`skipOffstage`, par défaut) comme un
/// `Offstage`, tout en restant dessiné : les tests trouvent l'écran courant
/// une seule fois, sans rien changer à leurs recherches.
class PhaseLayer extends SingleChildRenderObjectWidget {
  const PhaseLayer({super.key, required this.exiting, required super.child});

  final bool exiting;

  @override
  RenderProxyBox createRenderObject(BuildContext context) => RenderProxyBox();

  @override
  SingleChildRenderObjectElement createElement() => _PhaseLayerElement(this);
}

class _PhaseLayerElement extends SingleChildRenderObjectElement {
  _PhaseLayerElement(PhaseLayer super.widget);

  @override
  void debugVisitOnstageChildren(ElementVisitor visitor) {
    if ((widget as PhaseLayer).exiting) return;
    super.debugVisitOnstageChildren(visitor);
  }
}

/// La partie d'un écran qui glisse (le corps) ; la barre et le pied restent
/// en place. Hors de [PhaseMotion] (écran monté seul) : sans effet.
class PhaseSlide extends StatelessWidget {
  const PhaseSlide({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dx = context.dependOnInheritedWidgetOfExactType<_PhaseScope>()?.dx;
    return Transform.translate(
      key: PhaseMotion.slideKey,
      offset: Offset(dx ?? 0, 0),
      child: child,
    );
  }
}

/// FT-128, E2 (décision de Matéo) : ce qui apparaît ou disparaît avec une
/// phase sans glisser (les traits du fond de la page) suit le rythme de
/// MA13 — il s'efface en 200 ms avec l'écran qui sort, apparaît de 100 à
/// 300 ms avec l'écran qui entre ; fondu de 100 ms en moins de mouvement.
/// Premier affichage : tel quel.
class PhaseFade extends StatefulWidget {
  const PhaseFade({super.key, required this.shown, required this.child});

  final bool shown;
  final Widget child;

  static const Key fadeKey = Key('forge.phase.strokes.fade');

  @override
  State<PhaseFade> createState() => _PhaseFadeState();
}

class _PhaseFadeState extends State<PhaseFade>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = ForgeMotion.controller(
    vsync: this,
    duration: ForgeMotion.stepOut,
    value: widget.shown ? 1 : 0,
  );
  late Animation<double> _opacity = _curve(Duration.zero, ForgeMotion.stepOut);

  /// Encore dessiné (montré, ou en train de s'effacer).
  late bool _present = widget.shown;

  Animation<double> _curve(Duration delay, Duration length) {
    final total = delay + length;
    return CurvedAnimation(
      parent: _controller,
      curve: Interval(
        delay.inMicroseconds / total.inMicroseconds,
        1,
        curve: ForgeMotion.curve,
      ),
      reverseCurve: ForgeMotion.curve.flipped,
    );
  }

  @override
  void initState() {
    super.initState();
    // Effacé (valeur 0, sans attendre l'image d'après) : hors de l'arbre.
    _controller.addListener(() {
      if (_controller.value == 0 && !widget.shown && _present) {
        setState(() => _present = false);
      }
    });
  }

  @override
  void didUpdateWidget(PhaseFade old) {
    super.didUpdateWidget(old);
    if (old.shown == widget.shown) return;
    final reduced = ForgeMotion.reducedOf(context);
    if (widget.shown) {
      _present = true;
      if (reduced) {
        _controller.duration = ForgeMotion.reduced;
        _opacity = _curve(Duration.zero, ForgeMotion.reduced);
      } else {
        _controller.duration = ForgeMotion.stepInDelay + ForgeMotion.stepIn;
        _opacity = _curve(ForgeMotion.stepInDelay, ForgeMotion.stepIn);
      }
      _controller.forward(from: 0);
      return;
    }
    final length = reduced ? ForgeMotion.reduced : ForgeMotion.stepOut;
    _controller.reverseDuration = length;
    _opacity = _curve(Duration.zero, length);
    _controller.reverse(from: 1);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_present) return const SizedBox.shrink();
    return AnimatedBuilder(
      animation: _opacity,
      builder: (context, child) => Opacity(
        key: PhaseFade.fadeKey,
        opacity: _opacity.value.clamp(0.0, 1.0),
        child: child,
      ),
      child: widget.child,
    );
  }
}
