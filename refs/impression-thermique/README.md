# refs/impression-thermique — impression thermique de jetons

Supports du chantier « jetons thermiques » (EN-002, EN-003 et FT d'écrans).

| Fichier | Rôle |
|---------|------|
| `PROTOCOLE.md` | Protocole BLE « cat printer », format du ticket, points à vérifier à réception |
| `PROMPT-CLAUDE-DESIGN.md` | Prompt donné à Claude Design le 2026-10-06 |
| `carte-*.png`, `serie-3.png` | Rendus réels des tickets (EN-003) |
| `apercu-*.png` | Rendus du ticket à hauteur variable d'EN-002 (remplacé par EN-003) |

Les écrans sont dans la maquette du projet : [`refs/maquette/`](../maquette/README.md),
page 6, TH1 à TH5. L'ancienne page (`proxyforge-mobile-jetons.html`, export du
2026-10-07) est dans l'historique git, au commit `219fc39`. Les états qu'elle
dessinait et que la nouvelle maquette ne reprend pas (série vide, recherche,
pause, réglages d'impression, Bluetooth coupé…) gardent leur comportement
actuel.
