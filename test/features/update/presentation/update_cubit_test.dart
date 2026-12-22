import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/update/domain/app_version.dart';
import 'package:proxyforge/features/update/domain/update_checker.dart';
import 'package:proxyforge/features/update/presentation/update_cubit.dart';
import 'package:proxyforge/features/update/presentation/update_state.dart';

import '../../../support/update_fakes.dart';

/// FT-115 AC-4, AC-7, AC-9 : fréquence, version ignorée, source muette
/// (état FT-135 : « disponible » sans installation automatique).
void main() {
  const url = 'https://example.test/setup.exe';

  UpdateCubit cubit(
    FakeReleaseSource source, {
    FakeUpdateStore? store,
    FakeUrlOpener? opener,
    String local = '0.1.2',
  }) => UpdateCubit(
    checker: UpdateChecker(source: source, currentVersion: local),
    store: store ?? FakeUpdateStore(),
    opener: opener ?? FakeUrlOpener(),
    downloadUrl: url,
  );

  const available = UpdateAvailable(AppVersion(0, 1, 3));
  const idle = UpdateIdle();

  test('AC-5 - annonce la version plus récente', () async {
    final c = cubit(FakeReleaseSource(['v0.1.3']));
    await c.start();
    expect(c.state, available);
    await c.close();
  });

  test('AC-5 - rien quand la version est identique', () async {
    final c = cubit(FakeReleaseSource(['v0.1.2']));
    await c.start();
    expect(c.state, idle);
    await c.close();
  });

  test('AC-4 - au lancement puis toutes les 24 h, plus rien après la '
      'fermeture', () {
    fakeAsync((async) {
      final source = FakeReleaseSource(['v0.1.2']);
      final c = cubit(source);
      c.start();
      async.flushMicrotasks();
      expect(source.calls, 1);
      async.elapse(const Duration(hours: 23));
      expect(source.calls, 1);
      async.elapse(const Duration(hours: 1));
      expect(source.calls, 2);
      async.elapse(const Duration(hours: 24));
      expect(source.calls, 3);
      c.close();
      async.flushMicrotasks();
      async.elapse(const Duration(hours: 72));
      expect(source.calls, 3);
    });
  });

  test('AC-4 - une version publiée pendant la journée est annoncée', () {
    fakeAsync((async) {
      final source = FakeReleaseSource(['v0.1.2', 'v0.1.3']);
      final c = cubit(source);
      c.start();
      async.flushMicrotasks();
      expect(c.state, idle);
      async.elapse(const Duration(hours: 24));
      expect(c.state, available);
      c.close();
    });
  });

  test('AC-4 - un échec plus tard ne retire pas le bandeau', () {
    fakeAsync((async) {
      final source = FakeReleaseSource(['v0.1.3', null]);
      final c = cubit(source);
      c.start();
      async.flushMicrotasks();
      expect(c.state, available);
      async.elapse(const Duration(hours: 24));
      expect(c.state, available);
      c.close();
    });
  });

  test('AC-6 - Télécharger ouvre le lien', () async {
    final opener = FakeUrlOpener();
    final c = cubit(FakeReleaseSource(['v0.1.3']), opener: opener);
    await c.start();
    await c.download();
    expect(opener.opened, [url]);
    expect(c.state, available, reason: 'le bandeau reste');
    await c.close();
  });

  group('AC-7 - ignorer cette version', () {
    test('la croix retire le bandeau et mémorise la version', () async {
      final store = FakeUpdateStore();
      final c = cubit(FakeReleaseSource(['v0.1.3']), store: store);
      await c.start();
      await c.dismiss();
      expect(c.state, idle);
      expect(store.saved.map((r) => r.dismissed), ['0.1.3']);
      await c.close();
    });

    test(
      'au lancement suivant, la version ignorée ne fait pas de bandeau',
      () async {
        final c = cubit(
          FakeReleaseSource(['v0.1.3']),
          store: FakeUpdateStore('0.1.3'),
        );
        await c.start();
        expect(c.state, idle);
        await c.close();
      },
    );

    test('une version plus récente que celle ignorée en fait un', () async {
      final c = cubit(
        FakeReleaseSource(['v0.1.4']),
        store: FakeUpdateStore('0.1.3'),
      );
      await c.start();
      expect(c.state, const UpdateAvailable(AppVersion(0, 1, 4)));
      await c.close();
    });

    test('ignorée pendant la session : la recherche du lendemain ne la '
        'réaffiche pas', () {
      fakeAsync((async) {
        final c = cubit(FakeReleaseSource(['v0.1.3']));
        c.start();
        async.flushMicrotasks();
        c.dismiss();
        async.flushMicrotasks();
        async.elapse(const Duration(hours: 24));
        expect(c.state, idle);
        c.close();
      });
    });

    test('écriture impossible : le bandeau disparaît quand même', () async {
      final store = FakeUpdateStore()..failSave = true;
      final c = cubit(FakeReleaseSource(['v0.1.3']), store: store);
      await c.start();
      await c.dismiss();
      expect(c.state, idle);
      await c.close();
    });

    test('lecture impossible : aucune version ignorée', () async {
      final store = FakeUpdateStore('0.1.3')..failLoad = true;
      final c = cubit(FakeReleaseSource(['v0.1.3']), store: store);
      await c.start();
      expect(c.state, available);
      await c.close();
    });
  });

  test('AC-9 - source muette : rien, sans exception', () {
    fakeAsync((async) {
      final c = cubit(FakeReleaseSource(const [], never: true));
      c.start();
      async.elapse(const Duration(minutes: 5));
      expect(c.state, idle);
      c.close();
    });
  });

  test('AC-3 - source en erreur : rien, sans exception', () async {
    final c = cubit(FakeReleaseSource(const [], error: true));
    await c.start();
    expect(c.state, idle);
    await c.close();
  });

  test('une réponse arrivée après la fermeture est ignorée', () async {
    final c = cubit(FakeReleaseSource(['v0.1.3']));
    final started = c.start();
    await c.close();
    await started;
    expect(c.isClosed, isTrue);
  });
}
