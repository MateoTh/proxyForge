import 'package:flutter/widgets.dart';

import '../../domain/models/deck_entry.dart';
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

  // FT-045 — Aperçu
  static const backButton = Key('mobile.back');
  static const previewForgeButton = Key('mobile.preview.forge');
  static const modifiedBadge = Key('mobile.card.modified');
  static const sheet = Key('mobile.sheet');
  static const sheetScrim = Key('mobile.sheet.scrim');
  static const sheetClose = Key('mobile.sheet.close');
  static const sheetButton = Key('mobile.sheet.button');
  static const sheetRetry = Key('mobile.sheet.retry');

  static Key cardTile(CardKey key) => Key('mobile.card.${key.value}');
  static Key variantTile(CardKey key) => Key('mobile.variant.${key.value}');

  // FT-046 — Terminé
  static const sharePdfButton = Key('mobile.done.sharePdf');
  static const shareDecklistButton = Key('mobile.done.shareDecklist');
  static const newDecklistButton = Key('mobile.done.newDecklist');
  static const warningsRow = Key('mobile.done.warnings');

  static Key pageThumb(int index) => Key('mobile.done.page.$index');
}
