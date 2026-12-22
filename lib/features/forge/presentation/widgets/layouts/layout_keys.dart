import 'package:flutter/widgets.dart';

import '../../../domain/models/print_settings.dart';

/// Réglages de l'éditeur, dans l'ordre de la colonne (FT-137 ED3).
enum LayoutField { columns, rows, gapX, gapY, offsetX, offsetY }

/// Clés de la liste des dispositions, du dialogue de création et de
/// l'éditeur (FT-137 L2).
abstract final class LayoutKeys {
  static const list = ValueKey('layouts.list');
  static Key fixed(CutLayout kind) => ValueKey('layouts.fixed.${kind.name}');
  static Key custom(String id) => ValueKey('layouts.custom.$id');
  static const newLayout = ValueKey('layouts.new');

  /// Actions d'une ligne ; [row] : identifiant d'une perso, ou nom du type
  /// d'une fixe (`press`).
  static Key edit(String row) => ValueKey('layouts.edit.$row');
  static Key duplicate(String row) => ValueKey('layouts.duplicate.$row');
  static Key delete(String row) => ValueKey('layouts.delete.$row');

  // Création (ED2).
  static const newName = ValueKey('layouts.new.name');
  static const originMenu = ValueKey('layouts.new.origin');
  static const createAndEdit = ValueKey('layouts.new.create');

  // Éditeur (ED3).
  static const editor = ValueKey('layouts.editor');
  static const editorBack = ValueKey('layouts.editor.back');
  static const editorName = ValueKey('layouts.editor.name');
  static const editorDuplicate = ValueKey('layouts.editor.duplicate');
  static const editorDelete = ValueKey('layouts.editor.delete');
  static const count = ValueKey('layouts.editor.count');
  static const legend = ValueKey('layouts.editor.legend');
  static const problem = ValueKey('layouts.editor.problem');
  static const status = ValueKey('layouts.editor.status');
  static const save = ValueKey('layouts.editor.save');

  /// FT-137 L3 : export du fichier de coupe (ED7) et son toast (H5).
  static const exportCutFile = ValueKey('layouts.editor.exportCutFile');
  static const cutFileToast = ValueKey('layouts.cutFileToast');
  static const cancel = ValueKey('layouts.editor.cancel');
  static const recentre = ValueKey('layouts.editor.recentre');
  static const fillAll = ValueKey('layouts.editor.fillAll');
  static const silhouetteZone = ValueKey('layouts.editor.silhouetteZone');
  static Key slot(int number) => ValueKey('layouts.editor.slot.$number');
  static Key field(LayoutField f) => ValueKey('layouts.editor.${f.name}');
  static Key minus(LayoutField f) => ValueKey('layouts.editor.${f.name}.minus');
  static Key plus(LayoutField f) => ValueKey('layouts.editor.${f.name}.plus');

  // Supprimer (ED6b, ED6c).
  static const confirmDelete = ValueKey('layouts.delete.confirm');
  static const undoDelete = ValueKey('layouts.delete.undo');
}
