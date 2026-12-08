# refs/agrandir — maquette « Agrandir une carte »

Export Claude Design du 2026-12-07 (`~/Downloads/Maquette ProxyForge design
system-project.zip`), même projet que les maquettes précédentes (tokens
partagés). Répond au prompt `refs/proxyforge/PROMPT-CLAUDE-DESIGN-agrandir.md`.

| Fichier | Rôle |
|---------|------|
| `maquette/proxyforge-agrandir.dc.html` | **Référence design canonique** : approche 1 (aperçu au survol) et approche 2 (loupe + vue grande carte), A → F en clair et sombre ; G (mobile) et H (composants) pour l'approche 2 ; note de recommandation |
| `maquette/support.js` | runtime du canvas Claude Design (identique à `refs/langue/maquette/`) |
| `maquette/ios-frame.jsx` | cadre d'appareil iOS (planches mobiles) |
| `maquette/agrandir-img/*.jpg`, `*.png` | copies locales des images Scryfall, en secours quand Scryfall n'est pas joignable |

Ouvrir via un serveur HTTP local (`.claude/launch.json` → `mockup-agrandir`,
port 8771). La page charge `./_runtime/open-from-disk.js`, absent ici : c'est
le chargeur de l'export « ouvrir depuis le disque », sans effet servi en HTTP.
Les noms d'artistes « Prénom Nom » sont des espaces réservés (l'app lit le
champ `artist` de Scryfall).

Recommandation de Claude Design : **approche 2**. Une loupe ⤢ 28 × 28 en
bas-droite de la tuile survolée ou focalisée, ou la touche Espace, ouvre une
vue grande carte centrée (carte 380 × 531, fond assombri). La vue affiche les
infos (impression, langue, artiste, exemplaires, définition de l'image), une
bascule Recto / Verso (↑ ↓), ← → vers la carte voisine et « Changer
d'impression ». On la ferme avec Échap, Espace, un clic à côté ou ✕. Ouverte
depuis la bande des impressions, ← → passe d'une impression à l'autre, sans
rien appliquer avant « Utiliser cette impression ». Sur mobile : appui long
450 ms sur la tuile, loupe sur les vignettes de la feuille, plein écran avec
balayage, pincer-zoomer et toucher deux fois. Option pour plus tard : garder
Espace enfoncé pour un aperçu rapide (façon Coup d'œil).

Arbitrages de l'utilisateur (2026-12-07) : **approche 2 retenue** ; desktop
dans FT-084 (planches 2·A → 2·F2, H), mobile dans FT-085 (G1 → G5) ; la vue
d'un design perso et le plein écran mobile en mode impressions, sans
planche, sont extrapolés (de 2·B et 2·E / G3). L'option « Espace maintenu »
reste pour plus tard.

FT-084 (desktop, clos le 2026-12-08) : l'infobulle « Agrandir · Espace » de
la loupe et le raccourci Espace des planches 2·A / H ont été retirés après
l'essai réel (pivot du 2026-12-07, `specs/done/FT-084-agrandir-carte.md`).
Les planches G (mobile) servent à FT-085.
