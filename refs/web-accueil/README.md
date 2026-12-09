# refs/web-accueil — maquette « Version web : accueil et écrans du navigateur »

Export Claude Design du 2026-12-09 (`~/Downloads/Maquette ProxyForge design
system-project.zip`), même projet que les maquettes précédentes (tokens
partagés). Répond au prompt `refs/proxyforge/PROMPT-CLAUDE-DESIGN-web.md`.

| Fichier | Rôle |
|---------|------|
| `maquette/proxyforge-web.dc.html` | **Référence design canonique** : accueil direction A (A1 1280 et 720, A2 / A2b téléphone, A3 decklist collée, A4 exemple chargé), E « Récupérer la decklist » (E1 → E6), flux web (5 Réglages, 6 En cours / Terminé, 7 Chargement), 8 Composants, notes |
| `maquette/support.js` | runtime du canvas Claude Design (identique à `refs/agrandir/maquette/`) |
| `maquette/ios-frame.jsx` | cadre d'appareil iOS (planches téléphone) |
| `maquette/agrandir-img/` | copies locales des images Scryfall (reprises de `refs/agrandir/`), en secours quand Scryfall n'est pas joignable |

Ouvrir via un serveur HTTP local (`.claude/launch.json` → `mockup-web-accueil`,
port 8773). La page charge `./_runtime/open-from-disk.js`, absent ici : c'est
le chargeur de l'export « ouvrir depuis le disque », sans effet servi en HTTP.
Les polices viennent de Google Fonts **dans la maquette seulement** : sur le
site, Inter et JetBrains Mono sont embarquées avec l'app (règle « Scryfall
seul »).

Ce que dit l'export :
- **Direction A (engageante) retenue**, B (outil sobre) abandonnée ; vouvoiement
  partout.
- Ordinateur : accroche « Vos proxies Magic, prêts à imprimer. », champ
  decklist avec « ou déposez un .txt · Choisir un fichier… », « Essayer avec un
  exemple », trois garanties, vitrine (planche A4 avec repères de coupe +
  éventail de cartes, MOM 241 qui se retourne), trois étapes, mention en pied.
  Après collage : l'accroche se replie, la vitrine devient « Vos cartes ».
- Téléphone : accroche en décor de tête (fond `--hero`), « Essayer avec un
  exemple » sous le champ, ligne « Comment ça marche › » qui ouvre une feuille ;
  la note « upscale sur proxyforge Desktop » disparaît.
- **Ajout hors prompt — E « Récupérer la decklist »** : « Copier la decklist »
  (et « Télécharger decklist.txt ») dans le pied de l'Aperçu, confirmation,
  retour à l'accueil avec les lignes changées surlignées (« était 2ED 162 »).
- Réglages web : un seul panneau (plus d'onglets Deck · Rendu · Installation),
  groupe « Ce navigateur » (cache de la visite, « Vider le cache ») ; retirés :
  Upscale, Dossier de sortie, Upscayl, chemin du cache, suffixe Proxxied.
- En cours : « gardez cet onglet ouvert ». Terminé : « Télécharger » et
  « Ouvrir le PDF », rappel d'impression (100 %, bord court, planche de
  calibrage).
- Chargement : HTML/CSS pur, logo, nom, phrase, barre indéterminée, thème du
  système.
- Laissés ouverts par Claude Design : la sortie ZIP (Proxxied) sur le web, et
  « Couleur d'impression » (onglet Rendu) — ni l'un ni l'autre n'est dessiné.
