import 'package:equatable/equatable.dart';

import 'pdf_document.dart';
import 'print_plan.dart';

/// Un fichier PDF écrit (FT-011). Un run en écrit un, ou **deux** quand le
/// plan porte à la fois des planches recto-verso et des planches simple face
/// (FT-054).
class PdfResult extends Equatable {
  const PdfResult({
    required this.path,
    required this.pageCount,
    required this.bytes,
    required this.duplexPages,
    this.kind = PdfDocumentKind.single,
    this.plan,
  });

  final String path;
  final int pageCount;
  final int bytes;

  /// Pages de la section recto-verso en tête du fichier (FT-015) ; dans un
  /// fichier scindé (FT-054), vaut `pageCount` ou `0`.
  final int duplexPages;

  /// Nature du fichier (FT-054) : d'où vient son suffixe de nom.
  final PdfDocumentKind kind;

  /// Plan écrit dans ce fichier (FT-046) : de quoi rendre des vignettes.
  /// **Hors égalité** : c'est une charge utile, pas un fait du run.
  final PrintPlan? plan;

  @override
  List<Object?> get props => [path, pageCount, bytes, duplexPages, kind];
}
