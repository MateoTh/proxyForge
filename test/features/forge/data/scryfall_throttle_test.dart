import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/scryfall_throttle.dart';

void main() {
  group('FT-079 ScryfallThrottle', () {
    test('Concurrent callers leave one by one, minInterval apart', () {
      fakeAsync((async) {
        final start = DateTime.utc(2026, 11, 4);
        final throttle = ScryfallThrottle(
          clock: () => start.add(async.elapsed),
          delay: (d) => Future<void>.delayed(d),
        );
        final left = <int>[];
        for (var i = 0; i < 3; i++) {
          throttle.wait().then((_) => left.add(async.elapsed.inMilliseconds));
        }
        async.elapse(const Duration(seconds: 1));
        expect(left, [0, 120, 240]);
      });
    });
  });
}
