/// Horloge et attente contrôlées, partagées par les tests réseau.
class Ticker {
  Ticker(this.now);

  DateTime now;
  final List<Duration> delays = [];

  DateTime clock() => now;

  Future<void> delay(Duration d) async {
    delays.add(d);
    now = now.add(d);
  }
}
