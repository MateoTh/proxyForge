/// Nature d'un fichier PDF produit par un run (FT-054).
///
/// Sans image de dos, un plan porte deux sections : les planches recto-verso
/// (cartes à verso regroupées en tête, FT-015) puis les planches en simple
/// face. Elles partent dans **deux fichiers**, chacun imprimable d'un seul
/// travail ; un plan d'une seule section reste un fichier unique, au nom
/// historique.
enum PdfDocumentKind {
  /// Tout le plan dans un fichier : `<base>.pdf`.
  single(''),

  /// Planches recto-verso : `<base>-recto-verso.pdf`.
  duplex('-recto-verso'),

  /// Planches en simple face : `<base>-recto.pdf`.
  simplex('-recto');

  const PdfDocumentKind(this.fileSuffix);

  /// Suffixe ajouté au nom de base du run.
  final String fileSuffix;
}
