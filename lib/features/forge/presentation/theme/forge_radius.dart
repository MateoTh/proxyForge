/// Les trois rayons de Forge (FT-091). Chaque forme reçoit le sien selon ce
/// qu'elle représente : [card] pour une image ou une vignette de carte, [pill]
/// pour un badge ou un compteur, [none] pour tout le reste (contrôles, zones,
/// panneaux, feuilles, dialogues, barres).
abstract final class ForgeRadius {
  static const double none = 0, card = 4, pill = 999;
}
