import 'package:flutter/widgets.dart';

/// Clés stables pour les tests widget.
abstract final class ForgeKeys {
  static const decklistField = Key('forge.decklistField');
  static const forgeButton = Key('forge.forgeButton');
  static const cancelButton = Key('forge.cancelButton');
  static const settingsButton = Key('forge.settingsButton');
  static const settingsClose = Key('forge.settingsClose');
  static const settingsScrim = Key('forge.settingsScrim');
  static const suffixField = Key('forge.suffixField');
  static const previewButton = Key('forge.previewButton');
  static const printingsClose = Key('forge.printingsClose');

  // FT-012
  static Key segment(Object value) => Key('forge.segment.$value');
  static const paperMenu = Key('forge.paperMenu');
  static const backImageButton = Key('forge.backImageButton');
  static const backImageClear = Key('forge.backImageClear');
  static const revealZip = Key('forge.revealZip');
  static const revealPdf = Key('forge.revealPdf');
  static const openPdf = Key('forge.openPdf');
}
