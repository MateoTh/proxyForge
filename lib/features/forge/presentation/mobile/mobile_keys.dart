import 'package:flutter/widgets.dart';

import '../cubit/forge_state.dart';

/// Clés stables des écrans mobiles (FT-044) pour les tests widget.
abstract final class MobileKeys {
  static const decklistField = Key('mobile.decklistField');
  static const pasteButton = Key('mobile.paste');
  static const forgeButton = Key('mobile.forge');
  static const settingsButton = Key('mobile.settings');
  static const rowOutput = Key('mobile.row.output');
  static const rowBack = Key('mobile.row.back');
  static const rowTokens = Key('mobile.row.tokens');
  static const cancelButton = Key('mobile.cancel');
  static const retryButton = Key('mobile.retry');
  static const editButton = Key('mobile.edit');
  static const band = Key('mobile.band');
  static const bandBar = Key('mobile.band.bar');

  static Key stepRow(ForgeStep step) => Key('mobile.step.${step.name}');
  static Key stepBar(ForgeStep step) => Key('mobile.step.${step.name}.bar');
}
