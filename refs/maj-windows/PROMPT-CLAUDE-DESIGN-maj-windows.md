# proxyforge — Mise à jour en un clic (Windows) : états du bandeau

Prompt à envoyer à Claude Design (FT-135, 2026-12-21). Maquette attendue :
`refs/maj-windows/` (export HTML + note `.md`).

**Avant l'envoi** : ce prompt suit les recommandations de la spec FT-135
(Q3 échecs, Q4 moment, Q5 portable, Q7 copy). Si Matéo en retient une autre,
ajuster les règles 1–2 et les états 3b, 3c, 6 et 7 ci-dessous.

---

## Contexte — à respecter absolument

On **fait évoluer** l'application desktop proxyforge, dans le **même projet
Claude Design** que la maquette Forge (`forge-0-index` à `forge-7-web`,
charte `forge-1-charte`). Réutilise **exactement** ses jetons (`--bg`,
`--sf`, `--sf2`, `--hl`, `--bd`, `--fg1…fg4`, `--pr`, `--prt`, `--prbg`,
`--ok`, `--wa`, `--er`), ses icônes et sa ligne de message à icône
(`InlineNotice` : icône 16, texte, « · », lien souligné ; pages `forge-2`,
R2 et X1). Pas de nouvelle couleur, pas de nouvelle typo, pas de nouveau
composant si un existant suffit. Fenêtre **1280 × 720**, et **800** de large
au minimum. Thèmes clair **et** sombre. Textes en **français et en
anglais** (l'app a les deux langues).

## L'existant

Sous Windows, l'app cherche une nouvelle version au lancement. Quand il y en
a une, un **bandeau** apparaît **en haut de la fenêtre**, au-dessus de la
page (la page descend, rien n'est recouvert) :

- hauteur **40**, fond `--sf`, filet bas 1 px `--bd`, marges horizontales 24,
  rayon 0, sans ombre ;
- ligne de message : icône alerte 16 en `--wa`, « **proxyforge 0.1.9 est
  disponible** » · lien souligné « **Télécharger** » ;
- à droite, une croix 16 en `--fg3` (zone 32 × 32), info-bulle « Ignorer
  cette version ».

« Télécharger » ouvre le navigateur ; l'utilisateur installe lui-même.

## Ce qui change

L'app fait désormais la mise à jour elle-même : un clic télécharge
l'installeur (≈ 57 Mo) en arrière-plan, l'app vérifie le fichier, puis, sur
un second clic de l'utilisateur, elle se ferme, l'installeur s'exécute sans
fenêtre et relance l'app dans la nouvelle version. **Tout tient dans le
bandeau de 40** : pas de fenêtre, pas de dialogue, pas de page.

## Règles (fixées, à ne pas rediscuter)

1. Rien ne redémarre sans un clic. L'app reste utilisable pendant le
   téléchargement.
2. Pendant qu'une planche est en génération (écran **En cours**), et dans
   l'**Aperçu** (choix non enregistrés), « Redémarrer » est **indisponible**
   et le bandeau dit pourquoi.
3. Tout échec laisse l'ancienne version utilisable et propose **toujours** le
   lien manuel « Télécharger l'installeur ».
4. Aucun message technique (code d'erreur, empreinte, chemin de fichier).
5. La croix « Ignorer cette version » n'existe que dans l'état 1.

## Les états à dessiner

Pour chacun : clair et sombre, 1280 et 800 de large, français et anglais,
au-dessus de l'accueil (écran Repos de `forge-2`).

1. **Disponible** — « proxyforge 0.1.9 est disponible · **Mettre à jour** »
   (EN : « proxyforge 0.1.9 is available · **Update** »), croix à droite.
2. **Téléchargement** — « Téléchargement de proxyforge 0.1.9… 42 % »
   (EN : « Downloading proxyforge 0.1.9… 42% »), une **progression fine**
   (propose où : sous le texte, en bas du bandeau sur le filet…), action
   « Annuler » (EN : « Cancel »).
3. **Prêt** — « proxyforge 0.1.9 est prêt · **Redémarrer** »
   (EN : « proxyforge 0.1.9 is ready · **Restart** »).
   - 3b **Prêt, bloqué par la forge** (au-dessus de l'écran En cours) :
     « Redémarrer » indisponible, raison « Redémarrage possible à la fin de
     la forge » (EN : « You can restart when the forge is done »).
   - 3c **Prêt, bloqué par l'Aperçu** (au-dessus de l'Aperçu) : raison
     « Exporte ou termine ton deck pour redémarrer » (EN : « Export or
     finish your deck to restart »).
4. **Échec** (téléchargement coupé, fichier abîmé, installeur qui ne démarre
   pas) — « La mise à jour n'a pas abouti · Réessayer · Télécharger
   l'installeur » (EN : « The update didn't go through · Try again ·
   Download the installer »). Couleur : propose `--er` ou `--wa`.
5. **Échec constaté au lancement** (l'app redémarre encore dans l'ancienne
   version) — « La mise à jour vers 0.1.9 n'a pas abouti · Réessayer ·
   Télécharger l'installeur ». Après deux échecs : sans « Réessayer ».
6. **Faite** (premier lancement de la nouvelle version) — « proxyforge est à
   jour (0.1.9) » (EN : « proxyforge is up to date (0.1.9) »), en `--ok` ;
   dis s'il se ferme seul (au bout de combien) ou par une croix.
7. **Version portable** (`.zip`, sans installeur) — l'état d'aujourd'hui,
   inchangé : « … est disponible · Télécharger ». À montrer pour comparaison
   seulement.

## Ce qu'on attend de toi

- Une planche par état (1 à 7, avec 3b et 3c), en clair et en sombre, à
  1280 et à 800 ; à 800, montre comment le texte le plus long tient (il
  rétrécit plutôt que d'être coupé, comme aujourd'hui).
- La **transition** entre états (le bandeau change de contenu sur place, sa
  hauteur ne bouge pas).
- Une **note** courte : mesures (marges, espacements, épaisseur et couleur de
  la progression), couleurs de chaque état, comportement de l'état 6, et
  toute retouche de libellé que tu recommandes (en FR et en EN).
- Si une règle te paraît mal tenir à l'écran, dis-le dans la note plutôt
  que de la changer.
