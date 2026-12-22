import 'dart:io' as io;

import '../domain/ports/app_exit.dart';

/// Ferme l'app (FT-135) une fois l'installeur démarré. Les réglages sont
/// déjà écrits (écriture `.part` puis renommage à chaque changement).
class ProcessAppExit implements AppExit {
  const ProcessAppExit();

  @override
  void exit() => io.exit(0);
}
