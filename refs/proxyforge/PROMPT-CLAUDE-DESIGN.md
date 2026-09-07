# proxyforge — maquette d'application desktop (macOS + Windows)

## Ce que c'est

Un petit outil desktop **mono-fenêtre** qui transforme une decklist Magic (texte) en un ZIP
d'images de cartes haute résolution, prêt à importer dans Proxxied (impression de proxies,
usage perso). Pipeline entièrement déterministe, en 5 étapes, sans décision de l'utilisateur
en cours de route : **parse → résolution Scryfall → téléchargement → upscale (Upscayl, GPU) → ZIP**.

L'UI est un **formulaire**, pas un assistant : tout est visible en une fois, on remplit, on lance,
on regarde avancer, on récupère le ZIP. Pas de wizard, pas d'onglets, pas de marketing.

Public : un seul utilisateur technique (moi). Langue de l'interface : **français**.

## Contraintes

- Fenêtre desktop, taille de référence **960 × 680**, minimum 800 × 600. Densité desktop
  (pas de gros boutons mobiles), mais respirant.
- Thème **clair et sombre** (les deux maquettés).
- Look neutre et sobre, style « outil » (pense utilitaires macOS bien faits), pas d'illustrations.
  Doit rester crédible sur Windows.
- Noms de fichiers, codes d'extension et numéros de collection en **monospace**.
- Stack cible : Flutter Material 3 — reste sur des composants standards (boutons, segmented
  button, dropdown, linear progress, list tiles, snackbars, sheet). Pas de composants exotiques.

## Écrans / états à maquetter (un artboard par état)

### 1. Repos (avant lancement)
- **Zone de dépôt** pour un fichier `.txt` (drag & drop) avec bouton « Choisir un fichier… ».
  Sous la zone, en alternative : un **champ multiligne** où coller directement la decklist.
  Les deux ne sont pas exclusifs visuellement, mais un seul est actif à la fois.
- **Réglages en ligne**, sur une seule rangée :
  - Échelle : segmented button **×2 / ×3 / ×4** (×2 sélectionné par défaut).
  - Modèle : dropdown (liste dynamique ; exemples : `upscayl-standard-4x`,
    `upscayl-lite-4x`, `realesrgan-x4plus`, `remacri`).
  - Un bouton « Réglages… » (icône engrenage) qui ouvre le panneau de l'écran 5.
- **Indicateur Upscayl** : petite ligne d'état « Upscayl détecté — /Applications/Upscayl.app »
  (vert) ou « Upscayl introuvable » (orange) avec lien « Continuer sans upscale ».
- Bouton principal **« Forger »**, désactivé tant qu'il n'y a ni fichier ni texte.

### 2. En cours
- La zone de saisie se replie (résumé : « deck-test.txt — 68 lignes, 71 cartes »).
- **Cinq étapes** listées verticalement, chacune avec état (à faire / en cours / terminée) et
  une barre de progression pour l'étape active :
  1. Parsing de la decklist
  2. Résolution Scryfall — « 64 cartes uniques, lot 1/1 »
  3. Téléchargement — « 41 / 64 images (23 depuis le cache) »
  4. Upscale — « upscayl-standard-4x, ×2 » (progression indéterminée : le binaire ne
     remonte pas d'avancement fin)
  5. Construction du ZIP
- Bouton **« Annuler »**.

### 3. Terminé
- Bandeau de succès : « deck-test.zip — 71 fichiers, 412 Mo ».
- Bouton principal **« Révéler dans le Finder »** (« Révéler dans l'Explorateur » sur Windows),
  bouton secondaire « Nouvelle decklist ».
- **Panneau d'avertissements** (replié si vide, déplié sinon), trois sections :
  - « Lignes non reconnues (2) » — chaque ligne brute en monospace.
  - « Introuvables sur Scryfall (1) » — ex. `(PMID) 122p`.
  - « Upscale ignoré » — « upscayl a échoué, le ZIP contient les images brutes 745×1040 ».
    Cette section est un avertissement, pas une erreur : le ZIP est quand même produit.

### 4. Erreur bloquante
- Cas : aucune carte reconnue, ou Scryfall injoignable. Message clair, cause, action possible
  (« Réessayer », « Modifier la decklist »). Le formulaire reste accessible.

### 5. Panneau Réglages (sheet ou panneau latéral)
- **Format de la face arrière** : champ texte, valeur par défaut ` (back)`, avec aperçu live :
  `Kambal, Profiteering Mayor [2] (back).png`. Note discrète : « Convention attendue par
  Proxxied non confirmée ».
- **Fond perdu (bleed)** : simple note informative, pas de réglage : « Les images Scryfall sont
  sans bleed ; utiliser le réglage de bleed côté Proxxied ».
- **Cache** : chemin affiché en monospace + taille (« 1,3 Go, 412 images ») + bouton
  « Vider le cache ».
- **Upscayl** : chemin détecté, bouton « Choisir manuellement… » pour forcer un binaire.
- **Dossier de sortie** : chemin + « Modifier… ».

## Données d'exemple à utiliser dans les maquettes

Decklist réaliste (format `qty nom (EXT) numéro`) :
```
1 Kambal, Profiteering Mayor (OTJ) 211
1 Baron Bertram Graywater (OTJ) 195
4 Lightning Bolt (2ED) 162
1 Slaughter Specialist (PMID) 122p
1 Hunted Horror (CLB) 758
2 Adrix et Nev, jumemages (C21) 336
```
Ligne non reconnue à afficher : `Sideboard`. Introuvable : `(PMID) 122p`.

## Livrables

- Un artboard par état (1 à 5), en clair **et** en sombre → 10 artboards.
- Un artboard « composants » : l'étape de progression dans ses trois états, l'indicateur
  Upscayl dans ses deux états, une ligne d'avertissement.
- Reste fidèle à Material 3 pour que le passage en Flutter soit direct.
