import '../scryfall_throttle.dart' show Clock, Delay;

/// Une seule tâche à la fois, et [gap] au moins entre la **fin** de l'une et
/// le début de la suivante (FT-138) : un serveur lent n'est jamais sollicité
/// deux fois en même temps.
class SerialLane {
  SerialLane({required this.gap, required this.clock, required this.delay});

  final Duration gap;
  final Clock clock;
  final Delay delay;

  Future<void> _tail = Future.value();
  DateTime? _lastEnd;

  /// Exécute [task] à son tour. [check] est appelé juste avant l'attente et
  /// juste avant le départ : s'il lève, rien ne part.
  Future<T> run<T>(
    Future<T> Function() task, {
    required void Function() check,
  }) {
    final result = _tail.then((_) async {
      check();
      final last = _lastEnd;
      if (last != null) {
        final wait = gap - clock().difference(last);
        if (wait > Duration.zero) {
          await delay(wait);
          check();
        }
      }
      try {
        return await task();
      } finally {
        _lastEnd = clock();
      }
    });
    _tail = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }
}
