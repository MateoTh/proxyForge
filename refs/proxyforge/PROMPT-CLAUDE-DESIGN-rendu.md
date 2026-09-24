# proxyforge — Rendu : upscale de l'illustration et couleur d'impression

Deux tours envoyés à Claude Design le 2026-09-25. Maquette obtenue :
`refs/rendu/maquette/proxyforge-rendu.dc.html` (voir `refs/rendu/README.md`).

---

## Tour 1

### Contexte — à respecter absolument

On **ajoute** deux réglages au panneau Réglages v2 de l'application desktop
proxyforge, dans le **même projet Claude Design** que `proxyforge.dc.html`,
« Aperçu des cartes », « Réglages d'impression », « Jetons recto-verso » et
« Réglages v2 ». Réutilise **exactement** les tokens (`--bg`, `--sf`, `--sf2`,
`--hl`, `--bd`, `--fg1…fg4`, `--pr`, `--prt`, `--prbg`, `--ok`, `--wa`,
`--er`), les gabarits (boutons h 36/32 radius 8, contrôle segmenté h 32 avec
coche, menu déroulant, lignes « libellé à gauche, contrôle à droite », titres
de groupe 11/600 majuscules `--fg4`, une note par groupe en 13 `--fg3`, mono
pour les nombres, grisé à 0,45) et le panneau latéral droit de 480 px avec
les onglets `Deck` · `Installation`. Pas de nouvelle couleur, pas de nouvelle
typo. Fenêtre **960 × 680**, thèmes clair **et** sombre.

**Règle n° 1 : rien ne disparaît.** Tous les réglages actuels restent à leur
place, avec les mêmes libellés et les mêmes valeurs par défaut. **Les deux
nouveaux réglages ont pour valeur par défaut le comportement actuel** : un
utilisateur qui n'y touche pas obtient exactement le même PDF qu'avant.

### Le problème

1. **Upscale trop lisse.** L'upscale (Real-ESRGAN) rend les textes nets, mais
   lisse les illustrations (« look IA »). Les sources Scryfall (745 × 1040)
   sont déjà à 300 DPI : l'upscale sert surtout au texte. On veut doser
   l'upscale **sur l'illustration** seulement.
2. **Impressions sombres.** Les cartes imprimées sortent sombres et ternes,
   plus encore après plastification. On corrige dans le PDF : tons moyens
   éclaircis (noir et blanc fixes) + vibrance.

### Contenu à ajouter

- **Upscale de l'illustration** : curseur `0 %` → `100 %` par pas de 10,
  défaut 100 %, repères `Texte seul` / `Toute la carte`, loupe avant/après
  `Original` / `Rendu`. Grisé si `Ne pas upscaler`.
- **Couleur d'impression** : segmenté `Neutre` · `Lumineux` · `Vif` ·
  `Personnalisé`, défaut Neutre. Personnalisé : `Tons moyens` 0 → +30 (pas 5)
  et `Vibrance` 0 → +40 % (pas 5). Lumineux = `+15 · +10 %`, Vif = `+15 ·
  +25 %`. Paire de vignettes `Avant` / `Après`. PDF seulement ; grisé si
  Sortie = ZIP seul.
- **Aperçu** : interrupteur `Couleurs d'impression` (seulement si ≠ Neutre).
- **Cadre non reconnu** : badge sur la vignette, ligne `n cartes en upscale
  complet`.

---

## Tour 2 — correction

1. La **Planche de calibrage** existante (FT-057 : 2 pages recto/verso, sans
   carte, repères d'angle, PDF direct) **ne bouge pas**. Supprimer l'ancienne
   planche C.
2. Nouvelle **Planche couleur**, séparée : bouton secondaire `Planche
   couleur` (icône imprimante) en bas de l'onglet Rendu, légende « Imprimez,
   plastifiez, comparez, puis choisissez ci-dessus. », PDF direct
   `proxyforge-planche-couleur.pdf`, grisé sans deck (« Chargez un deck : la
   planche utilise sa première carte. ») ou en ZIP seul. Page : 1 page simple
   face, bande Couleur en taille réelle 63 × 88 (`Neutre`, `Lumineux`, `Vif`,
   `Actuel` si Personnalisé), bande Upscale ×3 (`0 %`, `30 %`, `Actuel`,
   `100 %`), pied « Plastifiez avant de comparer : la plastification assombrit
   les tons moyens. », sans repères d'angle.
3. États : **F1** aucun deck (emplacements vides « Chargez un deck pour voir
   l'aperçu. »), **F2** deck chargé non forgé (loupe « Après la première
   forge »), badge et ligne `n cartes` masqués à 100 %.
4. Retirer Upscayl : `realesrgan-x4plus`, « Moteur d'upscale intégré ».
