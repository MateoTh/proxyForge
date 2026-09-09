# Brief de portage — proxyforge : Python → Flutter/Dart

## Objectif

Porter `proxyforge.py` (script CLI Python, ~400 lignes) vers une application
desktop Flutter, distribuable sur **Windows et macOS**, sans dépendance Python.

Le script Python est la spécification de référence. Il est fonctionnel et testé.
Le lire en premier.

## Contexte métier

Impression de cartes à jouer Magic (proxies) pour usage personnel. Le pipeline
transforme une decklist texte en un ZIP d'images haute résolution, prêt à être
importé dans Proxxied (https://proxxied.com) qui gère la mise en page et
l'export PDF final.

## Décisions déjà prises — ne pas les rouvrir

1. **Réécriture complète en Dart.** Pas de sidecar Python (PyInstaller appelé en
   sous-processus). Cette option a été évaluée et écartée : deux toolchains,
   deux étapes de build, deux signatures, ~150 Mo de binaire.
2. **Ne pas embarquer `upscayl-bin`.** Upscayl est sous AGPL-3.0, le
   redistribuer imposerait ses obligations de licence. L'app doit *détecter*
   une installation Upscayl existante et échouer proprement avec un message
   clair si elle est absente.
3. **Ne pas embarquer Chromium / Playwright.** Si un pilotage navigateur est
   ajouté plus tard, il utilisera le Chrome installé sur la machine.

> **Révision du 2026-09-09 (FT-031)** : le moteur d'Upscayl est un fork du
> `realesrgan-ncnn-vulkan` de xinntao (MIT) ; ce moteur et les modèles
> Real-ESRGAN (BSD-3) sont désormais **embarqués**. Ce qui reste exclu :
> Upscayl l'application (AGPL), ses modèles maison, Chromium, Python.
>
> **FT-034 (2026-09-09)** : le binaire MIT 2022 corrompait les images ;
> remplacé par `upscayl-bin` (AGPL), embarqué comme helper séparé
> (agrégation, offre de source dans licenses/NOTICE). Modèles Real-ESRGAN BSD
> conservés.

## Correspondance des dépendances

| Python              | Dart / Flutter                         |
|---------------------|----------------------------------------|
| `requests`          | `package:http`                         |
| `subprocess.run`    | `Process.run` (dart:io)                |
| `zipfile`           | `package:archive`                      |
| `pathlib` / `shutil`| `dart:io` (`File`, `Directory`)        |
| `argparse`          | inutile (UI graphique)                 |
| `re`                | `RegExp` (attention : syntaxe Unicode) |
| sélection de fichier| `package:file_picker`                  |
| chemins de cache    | `package:path_provider`                |

## Spécification fonctionnelle

### 1. Parsing de la decklist

Format principal : `<qty> <nom> (<EXT>) <numero>`
Exemple : `1 Adrix et Nev, jumemages (C21) 336`

Contraintes à préserver :
- Le `x` optionnel après la quantité (`4x Lightning Bolt ...`).
- Les codes d'extension font 2 à 6 caractères alphanumériques.
- **Les numéros de collection ne sont pas numériques.** Ils peuvent contenir
  des lettres, des tirets, et les symboles `★` (U+2605) et `†` (U+2020).
  C'est une source de bug classique.
- Fallback sur `<qty> <nom>` seul, sans extension ni numéro.
- Ignorer les lignes vides et les commentaires (`#`, `//`).
- Les lignes non reconnues sont remontées à l'utilisateur, pas silencieusement
  jetées.

### 2. Résolution via l'API Scryfall

- Endpoint : `POST https://api.scryfall.com/cards/collection`
- Corps : `{"identifiers": [{"set": "c21", "collector_number": "336"}, ...]}`
  ou `{"name": "..."}` pour le fallback.
- **Maximum 75 identifiants par requête.** Découper en lots.
- La réponse renvoie `data` dans l'ordre demandé, et `not_found` séparément.
  Les entrées introuvables doivent être signalées à l'utilisateur.
- **User-Agent explicite obligatoire** (exigence Scryfall).
- **~100 ms entre les requêtes** (politique de rate limit Scryfall).
- Ne résoudre qu'une fois chaque carte unique, clé = `set-numero`.

### 3. Extraction des faces (logique délicate)

Une carte peut produire une ou deux images physiques. Le champ `layout` décide,
**pas** la présence de `card_faces` :

- Deux images si `layout` ∈ {`transform`, `modal_dfc`, `double_faced_token`,
  `reversible_card`} → itérer sur `card_faces[].image_uris.png`.
- **Une seule image** pour `split`, `adventure`, `flip`, `aftermath` : ces
  layouts possèdent `card_faces` mais une seule face imprimable. Se tromper ici
  produit des doublons dans le ZIP.
- Sinon : `image_uris.png` à la racine de l'objet carte.
- Repli sur `image_uris.large` si `png` est absent.

Les PNG Scryfall font 745×1040 px, soit ~300 dpi pour une carte de 63×88 mm.

### 4. Cache disque permanent

Indexé par `set-numero` + suffixe de face. Doit survivre entre les sessions :
une decklist partageant des cartes avec une précédente ne doit rien
retélécharger ni réupscaler. Utiliser `path_provider` pour un emplacement
correct par OS (`Library/Caches` sur macOS, `%LOCALAPPDATA%` sur Windows).

### 5. Upscale

Appel de `upscayl-bin` en sous-processus. Il accepte un dossier en entrée et en
sortie, donc **un seul appel traite tout le lot**.

Arguments : `-i <dossier_in> -o <dossier_out> -s <2|3|4> -n <modele>
-m <dossier_models> -f png`

Détection du binaire, par OS :
- **macOS** : sous `/Applications/Upscayl.app/Contents/Resources/`, chemin
  variable selon la version (parfois sous `app.asar.unpacked/resources/mac/bin/`).
  Sonder plusieurs candidats.
- **Windows** : `upscayl-bin.exe`, typiquement sous
  `C:\Program Files\Upscayl\resources\`. Attention à la **limite connue des
  chemins > 256 caractères** sur Windows, documentée par le projet Upscayl.
- Repli sur le `PATH` (`upscayl-bin`, ou `realesrgan-ncnn-vulkan`).

Les modèles disponibles varient selon la version installée. **Lister
dynamiquement** les fichiers `.param` du dossier `models` et les proposer dans
l'UI, plutôt que coder en dur une liste de noms.

Échelle par défaut : **×2**. Justification : les images source sont déjà à
300 dpi, donc le gain d'un ×4 porte sur le débruitage et le rendu perçu du
texte, pas sur la résolution utile. Le ×2 donne un résultat comparable pour un
quart du temps GPU.

Si l'upscale échoue, continuer avec les images brutes et le signaler. Ne pas
faire échouer tout le pipeline.

### 6. Déduplication et construction du ZIP

- Une carte unique n'est upscalée **qu'une seule fois**, même en 4 exemplaires.
  C'est l'optimisation principale du pipeline.
- Le ZIP contient ensuite **un fichier par exemplaire physique** (un 4x produit
  4 fichiers issus du même upscale), pour que la grille Proxxied se remplisse
  quelle que soit sa gestion des quantités.
- Nommage : `<Nom> [<n>].png`, le `[n]` omis si quantité = 1.
- Faces arrière : suffixe ` (back)` **en fin de nom**, après l'index de copie.
- Assainir les noms : retirer `<>:"/\|?*` et les caractères de contrôle. Plus
  strict sur Windows.

## Point non résolu — à conserver comme paramètre

La convention exacte d'appariement recto/verso attendue par l'Upload Library de
Proxxied n'est **pas confirmée**. Le suffixe ` (back)` est une hypothèse.
Exposer ce format en réglage plutôt que le figer.

Second point ouvert : les PNG Scryfall n'ont pas de fond perdu (bleed), alors
que l'Upload Library est documentée pour des images « pre-bleeded ». Proxxied
possède un réglage de bleed edge côté site qui devrait compenser, à valider
visuellement.

## Interface — cadrage minimal

Le pipeline est entièrement déterministe, sans décision intermédiaire. L'UI doit
rester un formulaire, pas un assistant :

- zone de dépôt pour le `.txt`, ou collage direct de la decklist
- sélecteur d'échelle (×2 / ×3 / ×4) et de modèle (liste dynamique)
- une barre de progression par étape (parse / résolution / téléchargement /
  upscale / zip)
- la liste des lignes non reconnues et des cartes introuvables sur Scryfall
- bouton de révélation du ZIP produit dans le Finder / l'Explorateur

## Distribution — à anticiper

- macOS : sans compte développeur Apple, Gatekeeper bloquera le `.app` sur toute
  machine autre que celle de compilation.
- Windows : sans certificat de signature, SmartScreen affichera un
  avertissement.

Acceptable pour un usage personnel, bloquant pour une diffusion large.
