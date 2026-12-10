import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/update/data/process_url_opener.dart';

/// FT-115 AC-6 : commande d'ouverture du lien, par plateforme.
void main() {
  const url = 'https://example.test/setup.exe';

  Future<List<Object>> commandFor(TargetPlatform platform) async {
    final calls = <List<Object>>[];
    await ProcessUrlOpener(
      platform: platform,
      run: (executable, arguments) async => calls.add([executable, arguments]),
    ).open(url);
    expect(calls, hasLength(1));
    return calls.single;
  }

  test('AC-6 - Windows : rundll32 url.dll,FileProtocolHandler', () async {
    expect(await commandFor(TargetPlatform.windows), [
      'rundll32',
      ['url.dll,FileProtocolHandler', url],
    ]);
  });

  test('macOS : open', () async {
    expect(await commandFor(TargetPlatform.macOS), [
      'open',
      [url],
    ]);
  });

  test('Linux : xdg-open', () async {
    expect(await commandFor(TargetPlatform.linux), [
      'xdg-open',
      [url],
    ]);
  });

  test('un échec du processus ne sort pas', () async {
    await ProcessUrlOpener(
      platform: TargetPlatform.windows,
      run: (_, _) async => throw StateError('no rundll32'),
    ).open(url);
  });
}
