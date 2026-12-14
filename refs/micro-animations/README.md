# refs/micro-animations — quatorze micro-animations (MA1 à MA14)

Export Claude Design du 2026-12-14, **version corrigée**
(`~/Downloads/proxyforge-micro-animations_1.zip`, avec
`~/Downloads/proxyforge-micro-animations_1.md`, identique à celui du ZIP).
C'est la page 16 du projet « Maquette ProxyForge design system ». La première
version (sans le suffixe `_1`) n'est **pas** reprise.

C'est la **référence canonique** du chantier micro-animations. Elle ne
redessine aucun écran : elle anime ceux de `refs/maquette/` et de
`refs/choix-des-arts/` (page 15), qui restent la référence de mise en page.

| Fichier | Contenu |
|---------|---------|
| `proxyforge-micro-animations.html` | les quatorze animations en boucle (thème sombre), leur version « moins de mouvement », cinq cas en thème clair, cinq au format téléphone 390 × 844 ; page sans script (CSS seul) |
| `proxyforge-micro-animations.md` | spécification : règles communes, durées, courbes, version réduite, lignes « Thème clair » et « Téléphone », tableau des propriétés animées |

## L'ouvrir

Servir le dossier `refs/` (pas seulement `refs/micro-animations/`) : la page
charge ses images depuis `../maquette/agrandir-img/`.

```bash
python3 -m http.server 8785 --directory refs
```

puis `http://localhost:8785/micro-animations/proxyforge-micro-animations.html`.
Les polices viennent d'un CDN (Google Fonts), dans la maquette seulement.
Si le système demande lui-même « moins de mouvement », la page ne joue que
les versions réduites.

## Écarts avec l'export

- **Images** : les 13 images de `agrandir-img/` de l'export sont identiques
  octet pour octet à celles de `refs/maquette/agrandir-img/` (vérifié le
  2026-12-14). Elles ne sont pas dupliquées : les 346 chemins
  `./agrandir-img/…` de la page ont été réécrits en
  `../maquette/agrandir-img/…`. Aucun autre changement dans le HTML
  (vérifié par `diff`).
- Le `.md` est repris tel quel.

## Ce qui fait foi

- Le **`.md`** pour les durées, les courbes, la version « moins de
  mouvement » de chaque animation et les lignes « Thème clair » et
  « Téléphone ».
- La page montre des **démonstrations** : boucles de 3 à 8 secondes, pointeur
  simulé. Ses durées de boucle ne sont pas les durées réelles, et ses
  extraits d'écran ne changent aucune mise en page de l'app.
- Écart validé par Matéo le 2026-12-14 : **MA3 sur téléphone**, le sens du
  chevron de la refonte du choix des arts fait foi (vers le bas quand la
  catégorie est dépliée, vers la droite quand elle est repliée) ; le chevron
  pivote donc d'un **quart de tour**, et non du demi-tour haut / bas que
  dit la page 16.
