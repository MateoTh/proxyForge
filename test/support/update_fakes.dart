import 'dart:async';

import 'package:proxyforge/features/update/domain/ports/dismissed_version_store.dart';
import 'package:proxyforge/features/update/domain/ports/release_source.dart';
import 'package:proxyforge/features/update/domain/ports/url_opener.dart';

/// FT-115 : source de version simulée. [tags] est lu à chaque appel (le
/// dernier reste) ; [error] fait lever la source ; [never] ne répond jamais.
class FakeReleaseSource implements ReleaseSource {
  FakeReleaseSource(this.tags, {this.error = false, this.never = false});

  final List<String?> tags;
  final bool error;
  final bool never;
  int calls = 0;

  @override
  Future<String?> latestTag() {
    calls++;
    if (never) return Completer<String?>().future;
    if (error) return Future.error(StateError('offline'));
    if (tags.isEmpty) return Future.value();
    return Future.value(tags[(calls - 1).clamp(0, tags.length - 1)]);
  }
}

class FakeDismissedVersionStore implements DismissedVersionStore {
  FakeDismissedVersionStore([this.dismissed]);

  String? dismissed;
  bool failLoad = false;
  bool failSave = false;
  final List<String> saved = [];

  @override
  Future<String?> load() async {
    if (failLoad) throw StateError('disk');
    return dismissed;
  }

  @override
  Future<void> save(String version) async {
    if (failSave) throw StateError('disk');
    saved.add(version);
    dismissed = version;
  }
}

class FakeUrlOpener implements UrlOpener {
  final List<String> opened = [];

  @override
  Future<void> open(String url) async => opened.add(url);
}
