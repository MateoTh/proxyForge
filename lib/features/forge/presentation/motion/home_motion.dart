import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../cubit/forge_state.dart';
import '../theme/forge_motion.dart';
import '../widgets/game_scope.dart';

/// FT-128 L2 : le mouvement de l'accueil — MA7 (analyse de la decklist :
/// les chiffres du compte roulent, l'avis d'une ligne fautive tremble) et
/// MA9 (dépôt d'un fichier sur la carte decklist : le contour d'accent
/// respire, le texte déposé apparaît).
abstract final class HomeMotion {
  /// MA7 : fondu du compte en moins de mouvement.
  static const countFade = Key('forge.motion.home.countFade');

  /// MA7 : bande verticale d'un nombre qui roule.
  static const rollStrip = Key('forge.motion.home.rollStrip');

  /// MA7 : translation horizontale de l'avis (tremblement).
  static const shakeSlide = Key('forge.motion.home.shakeSlide');

  /// MA7 réduit : filet de 2 px à gauche de l'avis (Q2).
  static const shakeRule = Key('forge.motion.home.shakeRule');

  /// MA9 : opacité du contour d'accent (respiration).
  static const dropContour = Key('forge.motion.home.dropContour');

  /// MA9 : opacité du calque de dépôt (fondu en moins de mouvement).
  static const dropFade = Key('forge.motion.home.dropFade');

  /// MA9 : apparition du texte déposé dans le champ (P4).
  static const fieldFade = Key('forge.motion.home.fieldFade');

  /// R7 : `min(1 s, 400 ms + 20 ms × valeur)`.
  static const Duration countBase = Duration(milliseconds: 400);
  static const Duration countStep = Duration(milliseconds: 20);

  /// MA9 : opacité basse du contour qui respire (maquette : 0,3 ↔ 1).
  static const double breatheLow = 0.3;

  /// MA9 : courbe de la respiration (maquette : `ease-in-out`).
  static const Curve breatheCurve = Curves.easeInOut;

  /// Positions du tremblement (maquette, `ma44`) : 0, −5, +5, −4, +3, 0, à
  /// intervalles égaux, en ligne droite entre deux.
  static const List<double> _shake = [0, -1, 1, -0.8, 0.6, 0];

  /// R7 : durée du roulement pour [values] — la plus grande des valeurs
  /// fixe la durée, les deux compteurs finissent ensemble.
  static Duration countDuration(List<int> values) {
    final top = values.fold(0, math.max);
    final d = countBase + countStep * top;
    return d > ForgeMotion.counterMax ? ForgeMotion.counterMax : d;
  }

  /// Décalage horizontal du tremblement à l'instant [t] (0 → 1).
  static double shakeAt(double t) {
    final x = t.clamp(0.0, 1.0) * (_shake.length - 1);
    final i = x.floor().clamp(0, _shake.length - 2);
    final f = x - i;
    final k = _shake[i] + (_shake[i + 1] - _shake[i]) * f;
    return k * ForgeMotion.shakeAmplitude;
  }

  /// Opacité du contour à la position [v] (0 → 1) de la respiration.
  static double breatheOpacity(double v) =>
      breatheLow + (1 - breatheLow) * breatheCurve.transform(v);

  /// P13 : le texte change de plus d'une ligne d'un coup (collage, « Coller »
  /// du téléphone) ou vient d'un fichier ; jamais pour une frappe
  /// ordinaire (un caractère, Entrée) ni pour des lignes supprimées.
  static bool rollsOnChange({
    required String before,
    required String after,
    required bool fromFile,
  }) {
    if (before == after) return false;
    if (fromFile) return true;
    final shortest = math.min(before.length, after.length);
    var head = 0;
    while (head < shortest &&
        before.codeUnitAt(head) == after.codeUnitAt(head)) {
      head++;
    }
    var tail = 0;
    while (tail < shortest - head &&
        before.codeUnitAt(before.length - 1 - tail) ==
            after.codeUnitAt(after.length - 1 - tail)) {
      tail++;
    }
    final inserted = after.substring(head, after.length - tail);
    return inserted.contains('\n') && inserted.trim().isNotEmpty;
  }

  /// Le nombre de lignes non reconnues ne fait que croître : une nouvelle
  /// ligne fautive (MA7).
  static bool newFault({required int before, required int after}) =>
      after > before;
}

/// FT-128 : un signal à jouer une seule fois — une animation le prend en
/// démarrant ; un widget remonté plus tard ne le rejoue pas.
class MotionCue {
  bool _taken = false;

  /// Vrai la première fois seulement.
  bool take() {
    if (_taken) return false;
    _taken = true;
    return true;
  }
}

/// MA7 : suit la decklist d'un état à l'autre de l'accueil et donne à
/// [builder] les signaux du roulement (collage, fichier : P13) et du
/// tremblement (nouvelle ligne fautive). « Essayer un exemple » ([example])
/// ne roule pas : la ligne devient « Exemple chargé ».
class HomeCues extends StatefulWidget {
  const HomeCues({
    super.key,
    required this.input,
    required this.builder,
    this.example,
  });

  final DecklistInput input;
  final String? example;
  final Widget Function(BuildContext context, MotionCue? roll, MotionCue? shake)
  builder;

  @override
  State<HomeCues> createState() => _HomeCuesState();
}

class _HomeCuesState extends State<HomeCues> {
  MotionCue? _roll;
  MotionCue? _shake;

  @override
  void didUpdateWidget(HomeCues old) {
    super.didUpdateWidget(old);
    final before = old.input.text ?? '';
    final input = widget.input;
    final after = input.text ?? '';
    if (before == after) return;
    final fromFile = input is FileDecklist && input != old.input;
    if (after != widget.example &&
        HomeMotion.rollsOnChange(
          before: before,
          after: after,
          fromFile: fromFile,
        )) {
      _roll = MotionCue();
    }
    final parser = GameScope.parserOf(context);
    int faults(String text) =>
        text.trim().isEmpty ? 0 : parser.parse(text).unrecognized.length;
    if (HomeMotion.newFault(before: faults(before), after: faults(after))) {
      _shake = MotionCue();
    }
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _roll, _shake);
}

final RegExp _digits = RegExp(r'\d+');

List<int> _numbersIn(String text) => [
  for (final m in _digits.allMatches(text)) int.parse(m.group(0)!),
];

/// MA7 : « N lignes, N cartes reconnues » dont les chiffres roulent jusqu'à
/// leur valeur quand [cue] est neuf. Le texte final (mots, pluriel,
/// sémantique) est dans l'arbre dès la première image : seuls ses chiffres
/// sont rendus transparents pendant le roulement, et des bandes de nombres
/// qui défilent verticalement (hors sémantique) se posent par-dessus. Au
/// repos : le `Text` d'avant, à l'identique.
class CountRoll extends StatefulWidget {
  const CountRoll({
    super.key,
    required this.text,
    required this.style,
    this.cue,
  });

  final String text;
  final TextStyle style;
  final MotionCue? cue;

  @override
  State<CountRoll> createState() => _CountRollState();
}

class _CountRollState extends State<CountRoll>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = ForgeMotion.controller(
    vsync: this,
    duration: ForgeMotion.counterMax,
    value: 1,
  );
  List<int> _from = const [];
  List<int> _to = const [];
  bool _fade = false;
  bool _pending = false;

  bool get _running => _controller.value < 1;

  @override
  void initState() {
    super.initState();
    _to = _numbersIn(widget.text);
    _pending = widget.cue?.take() ?? false;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_pending) {
      _pending = false;
      _start(List.filled(_to.length, 0));
    }
  }

  @override
  void didUpdateWidget(CountRoll old) {
    super.didUpdateWidget(old);
    final cue = widget.cue;
    if (cue != old.cue && cue != null && cue.take()) {
      final to = _numbersIn(widget.text);
      var from = _running && !_fade
          ? [for (var i = 0; i < _to.length; i++) _valueAt(i).round()]
          : _numbersIn(old.text);
      if (from.length != to.length) from = List.filled(to.length, 0);
      _to = to;
      _start(from);
    } else if (widget.text != old.text) {
      // Une frappe : la valeur finale, sans roulement.
      _controller.value = 1;
      _to = _numbersIn(widget.text);
      _from = _to;
    }
  }

  void _start(List<int> from) {
    _from = from;
    if (_to.isEmpty) return;
    _fade = ForgeMotion.reducedOf(context);
    _controller.duration = _fade
        ? ForgeMotion.reduced
        : HomeMotion.countDuration(_to);
    _controller.forward(from: 0);
  }

  double _valueAt(int i) {
    final k = ForgeMotion.curve.transform(_controller.value);
    return _from[i] + (_to[i] - _from[i]) * k;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) {
      final plain = Text(widget.text, style: widget.style);
      if (!_running) return plain;
      if (_fade) {
        return Opacity(
          key: HomeMotion.countFade,
          opacity: ForgeMotion.curve.transform(_controller.value),
          alwaysIncludeSemantics: true,
          child: plain,
        );
      }
      return LayoutBuilder(builder: _rolling);
    },
  );

  Widget _rolling(BuildContext context, BoxConstraints box) {
    final text = widget.text;
    final matches = _digits.allMatches(text).toList();
    final style = DefaultTextStyle.of(context).style.merge(widget.style);
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.maybeTextScalerOf(context) ?? TextScaler.noScaling,
    )..layout(maxWidth: box.maxWidth);
    // Les chiffres du texte final, transparents (même couleur, alpha 0).
    final hidden = widget.style.copyWith(
      color: (style.color ?? widget.style.color)?.withValues(alpha: 0),
    );
    final spans = <TextSpan>[];
    var at = 0;
    for (final m in matches) {
      if (m.start > at) spans.add(TextSpan(text: text.substring(at, m.start)));
      spans.add(TextSpan(text: m.group(0), style: hidden));
      at = m.end;
    }
    if (at < text.length) spans.add(TextSpan(text: text.substring(at)));
    final columns = <Widget>[];
    for (var i = 0; i < matches.length && i < _to.length; i++) {
      final boxes = painter.getBoxesForSelection(
        TextSelection(
          baseOffset: matches[i].start,
          extentOffset: matches[i].end,
        ),
      );
      if (boxes.isEmpty) continue;
      final rect = boxes.first.toRect();
      columns.add(
        Positioned.fromRect(
          rect: rect,
          child: ExcludeSemantics(
            child: RollingNumber(
              value: _valueAt(i),
              height: rect.height,
              style: widget.style,
            ),
          ),
        ),
      );
    }
    painter.dispose();
    return Stack(
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        Text.rich(TextSpan(children: spans), style: widget.style),
        ...columns,
      ],
    );
  }
}

/// MA7 : un nombre qui défile verticalement — la bande porte l'entier
/// affiché et le suivant, montée de la partie décimale de [value] ; rognée
/// à une ligne de [height], alignée à droite (chiffres alignés sur la
/// valeur finale).
class RollingNumber extends StatelessWidget {
  const RollingNumber({
    super.key,
    required this.value,
    required this.height,
    required this.style,
  });

  final double value;
  final double height;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final low = value.floor();
    final frac = value - low;
    Widget line(int n) => SizedBox(
      height: height,
      child: Align(
        alignment: Alignment.topRight,
        child: Text('$n', style: style, maxLines: 1, softWrap: false),
      ),
    );
    return ClipRect(
      child: OverflowBox(
        alignment: Alignment.topCenter,
        minHeight: 0,
        maxHeight: 2 * height,
        child: Transform.translate(
          key: HomeMotion.rollStrip,
          offset: Offset(0, -frac * height),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [line(low), line(low + 1)],
          ),
        ),
      ),
    );
  }
}

/// MA7 : l'avis « Ligne N non reconnue » tremble une fois (300 ms, ±5 px)
/// quand [cue] est neuf. Moins de mouvement : pas de tremblement ; l'avis
/// garde sa couleur et reçoit un filet de 2 px à gauche dans [color] (Q2),
/// dessiné hors de sa boîte (aucune taille ne change).
class NoticeShake extends StatefulWidget {
  const NoticeShake({
    super.key,
    required this.color,
    required this.child,
    this.cue,
  });

  final Color color;
  final MotionCue? cue;
  final Widget child;

  @override
  State<NoticeShake> createState() => _NoticeShakeState();
}

class _NoticeShakeState extends State<NoticeShake>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = ForgeMotion.controller(
    vsync: this,
    duration: ForgeMotion.shake,
    value: 1,
  );
  bool _pending = false;

  @override
  void initState() {
    super.initState();
    _pending = widget.cue?.take() ?? false;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_pending) {
      _pending = false;
      _play();
    }
  }

  @override
  void didUpdateWidget(NoticeShake old) {
    super.didUpdateWidget(old);
    final cue = widget.cue;
    if (cue != old.cue && cue != null && cue.take()) _play();
  }

  void _play() {
    if (ForgeMotion.reducedOf(context)) return;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = ForgeMotion.reducedOf(context);
    final child = reduced
        ? CustomPaint(
            key: HomeMotion.shakeRule,
            foregroundPainter: NoticeRulePainter(widget.color),
            child: widget.child,
          )
        : widget.child;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Transform.translate(
        key: HomeMotion.shakeSlide,
        offset: Offset(reduced ? 0 : HomeMotion.shakeAt(_controller.value), 0),
        child: child,
      ),
      child: child,
    );
  }
}

/// Filet de 2 px à gauche de l'avis, à [gap] px de sa boîte (Q2).
class NoticeRulePainter extends CustomPainter {
  const NoticeRulePainter(this.color);

  final Color color;

  static const double width = 2;
  static const double gap = 6;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(-gap - width, 0, width, size.height),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(NoticeRulePainter old) => old.color != color;
}

/// MA9 : le calque de dépôt tant qu'un fichier survole la carte
/// ([hovering]) — son contour respire (opacité 0,3 ↔ 1, 0,6 s aller, 0,6 s
/// retour, en boucle) ; à la sortie la boucle s'arrête et le calque quitte
/// l'arbre (aucun ticker ne survit). Moins de mouvement : contour fixe,
/// calque en fondu de 100 ms à l'entrée et à la sortie.
class DropBreathe extends StatefulWidget {
  const DropBreathe({super.key, required this.hovering, required this.builder});

  final bool hovering;

  /// Le calque, avec l'opacité de son contour.
  final Widget Function(BuildContext context, double contour) builder;

  @override
  State<DropBreathe> createState() => _DropBreatheState();
}

class _DropBreatheState extends State<DropBreathe>
    with TickerProviderStateMixin {
  late final AnimationController _breath = ForgeMotion.controller(
    vsync: this,
    duration: ForgeMotion.breathe,
  );
  late final AnimationController _presence = ForgeMotion.controller(
    vsync: this,
    duration: ForgeMotion.reduced,
  );
  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(DropBreathe old) {
    super.didUpdateWidget(old);
    if (old.hovering != widget.hovering) _sync();
  }

  void _sync() {
    _reduced = ForgeMotion.reducedOf(context);
    if (widget.hovering) {
      if (_reduced) {
        _breath.stop();
        if (_presence.value < 1) _presence.forward();
      } else {
        _presence.value = 1;
        if (!_breath.isAnimating) {
          _breath.value = 0;
          _breath.repeat(reverse: true);
        }
      }
    } else {
      _breath.stop();
      _breath.value = 0;
      if (_reduced) {
        if (_presence.value > 0) _presence.reverse();
      } else {
        _presence.value = 0;
      }
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    _presence.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([_breath, _presence]),
    builder: (context, _) {
      final p = _presence.value;
      if (p == 0 && !widget.hovering) return const SizedBox.shrink();
      final contour = _reduced ? 1.0 : HomeMotion.breatheOpacity(_breath.value);
      return Opacity(
        key: HomeMotion.dropFade,
        // Courbe amortie à l'entrée comme à la sortie.
        opacity: !_reduced
            ? 1
            : widget.hovering
            ? ForgeMotion.curve.transform(p)
            : 1 - ForgeMotion.curve.transform(1 - p),
        child: widget.builder(context, contour),
      );
    },
  );
}

/// MA9 : [child] apparaît en fondu ([ForgeMotion.dropText], 100 ms en moins
/// de mouvement) quand [cue] est neuf (P4 : le texte déposé). Au repos :
/// pleinement opaque ; jamais de pointeur bloqué.
class CueFade extends StatefulWidget {
  const CueFade({super.key, required this.child, this.cue});

  final MotionCue? cue;
  final Widget child;

  @override
  State<CueFade> createState() => _CueFadeState();
}

class _CueFadeState extends State<CueFade> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = ForgeMotion.controller(
    vsync: this,
    duration: ForgeMotion.dropText,
    value: 1,
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: ForgeMotion.curve,
  );

  @override
  void didUpdateWidget(CueFade old) {
    super.didUpdateWidget(old);
    final cue = widget.cue;
    if (cue != old.cue && cue != null && cue.take()) {
      _controller.duration = ForgeMotion.pick(
        ForgeMotion.dropText,
        reduced: ForgeMotion.reducedOf(context),
      );
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    key: HomeMotion.fieldFade,
    opacity: _opacity,
    alwaysIncludeSemantics: true,
    child: widget.child,
  );
}
