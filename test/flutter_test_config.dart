import 'dart:async';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

/// FT-130 (R1, AC-8) : l'environnement de test est en `en_US` ; avec le
/// repli sur l'anglais, l'app y passerait en anglais. La suite tourne donc
/// avec un système en français, comme avant FT-130 ; les tests de l'anglais
/// le demandent explicitement (`localesTestValue`).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .localesTestValue = const [
      Locale('fr', 'FR'),
    ];
  });
  await testMain();
}
