import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/no_engine_locator.dart';
import 'package:proxyforge/features/forge/domain/ports/engine_locator.dart';

/// EN-001 AC-4 : sur mobile il n'y a pas de moteur d'upscale — le
/// localisateur répond « indisponible » sans sonder le disque.
void main() {
  test('AC-4 - NoEngineLocator always reports EngineUnavailable', () async {
    const EngineLocator locator = NoEngineLocator();

    expect(await locator.detect(), const EngineUnavailable());
  });
}
