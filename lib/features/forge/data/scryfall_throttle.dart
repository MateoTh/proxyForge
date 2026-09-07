typedef Clock = DateTime Function();
typedef Delay = Future<void> Function(Duration duration);

Future<void> realDelay(Duration d) => Future<void>.delayed(d);

/// Politique Scryfall : ~100 ms entre deux requêtes. Horloge et attente
/// injectables pour les tests.
class ScryfallThrottle {
  ScryfallThrottle({
    this.minInterval = const Duration(milliseconds: 120),
    this._clock = DateTime.now,
    this._delay = realDelay,
  });

  final Duration minInterval;
  final Clock _clock;
  final Delay _delay;

  DateTime? _last;

  /// Pause entre deux tentatives (même attente injectée, pour les tests).
  Future<void> pause(Duration d) => _delay(d);

  /// Attend le reliquat de [minInterval] depuis la dernière requête, puis
  /// marque l'instant de celle qui va partir.
  Future<void> wait() async {
    final last = _last;
    if (last != null) {
      final remaining = minInterval - _clock().difference(last);
      if (remaining > Duration.zero) await _delay(remaining);
    }
    _last = _clock();
  }
}
