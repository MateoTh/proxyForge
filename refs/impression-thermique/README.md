# refs/impression-thermique — impression thermique de jetons

Supports du chantier « jetons thermiques » (EN-002, EN-003 et FT d'écrans).

| Fichier | Rôle |
|---------|------|
| `PROTOCOLE.md` | Protocole BLE « cat printer », format du ticket, points à vérifier à réception |
| `PROMPT-CLAUDE-DESIGN.md` | Prompt donné à Claude Design le 2026-10-06 |
| `proxyforge-mobile-jetons.html` | **Référence design canonique** des écrans (export Claude Design du 2026-10-07, `~/Downloads/proxyforge - Mobile Jetons.html`) |
| `carte-*.png`, `serie-3.png` | Rendus réels des tickets (EN-003), affichés par la maquette |
| `apercu-*.png` | Rendus du ticket à hauteur variable d'EN-002 (remplacé par EN-003) |

La maquette est un bundle auto-extractible : l'ouvrir via un serveur HTTP
local, pas en `file://`. Elle charge les tickets depuis le chemin relatif
`refs/impression-thermique/` : servir un dossier qui contient la page et ce
sous-dossier (sinon un cadre pointillé remplace chaque ticket).

Rangées (`Na` iPhone clair · `Nb` iPhone sombre · `Nc` Pixel clair, puis
états supplémentaires en iPhone clair) :

| # | Écran |
|---|-------|
| 1 | Accueil : « Proxies d'un deck » / « Jetons thermiques », imprimante mémorisée ; 1d Repos gagne un retour |
| 2 | Jetons thermiques, série vide, bandeau imprimante (connectée / aucune) |
| 3 | Résultats de recherche (grille 2 colonnes) ; 3d chargement, 3e aucun résultat, 3f Scryfall injoignable |
| 4 | Aperçu d'un ticket (bottom sheet, quantité, Ajouter à la série / Imprimer maintenant) |
| 5 | Série prête (lignes + compteur, balayage, Voir la bande, pied Imprimer la série + papier) |
| 6 | Choix de l'imprimante (compatible, non pris en charge, autres) ; 6d Bluetooth désactivé, 6e autorisation refusée, 6f aucune |
| 7 | Impression en cours, pause, terminé, erreurs |
| 8 | Réglages d'impression (noirceur, imprimante associée, papier) |
| 9 | Pont depuis l'écran Jetons de la decklist (optionnel) |
| 10 | Composants |

Le source HTML fait foi (tokens, dimensions, copy), pas un rendu. Cette
maquette reste dans `refs/` tant qu'elle est citée comme référence
canonique par une spec (design-freeze).
