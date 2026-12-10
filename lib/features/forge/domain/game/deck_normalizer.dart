/// Port facultatif (FT-118) : un jeu dont les fichiers de deck ne sont pas
/// des lignes « quantité + carte » (le `.ydk` et le lien `ydke://` de
/// Yu-Gi-Oh!) les **convertit** en un texte que son parseur, le réécrivain
/// de decklist et l'utilisateur lisent ligne à ligne.
///
/// La conversion est pure, sans réseau, et idempotente ; un texte qui n'est
/// pas à convertir est rendu tel quel. Le Cubit l'applique chaque fois que
/// le jeu lit le texte (saisie, collage, fichier, changement de jeu).
abstract interface class DeckNormalizer {
  String normalize(String text);
}
