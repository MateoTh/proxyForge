---
id: FT-135
title: "Desktop Windows : mise à jour en un clic (l'app télécharge l'installeur, le vérifie, le lance en silencieux et redémarre)"
status: done
priority: high
assigned_to: "Matéo"
assigned_agent: "claude"
depends_on: [FT-083, FT-110, FT-115, FT-130]
evolves: "FT-115 (bandeau de mise à jour : le lien « Télécharger » devient une mise à jour faite par l'app)"
created: 2026-12-21
updated: 2026-12-24
started: 2026-12-21
completed: 2026-12-24
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-135 — Desktop Windows : mise à jour en un clic

> **Figée le 2026-12-22** sur la réponse de Matéo à Q1–Q7 (« Je valide
> tout » : recommandations retenues). **Pas de maquette Claude Design**
> (décision de Matéo du 2026-12-22, ci-dessous) : le contrat UI est une
> interprétation du design system Forge, validée sur captures. **Q8** :
> pas de PC Windows pour l'instant (Matéo, 2026-12-22) ; essai automatique
> prêt, à lancer sur son mot (push).

## Contexte

Depuis FT-115 (v0.1.3), l'app Windows cherche une nouvelle version au
lancement puis toutes les 24 h, et affiche un bandeau « proxyforge X.Y.Z est
disponible · Télécharger ». Le lien ouvre l'installeur dans le navigateur ;
l'utilisateur doit l'enregistrer, le lancer, passer l'alerte SmartScreen,
suivre l'assistant, puis relancer l'app. Matéo (2026-12-21) : « ça n'est pas
une mise à jour, on se contente d'écraser ». Il veut un bouton, et l'app se
met à jour puis redémarre.

### Existant lu sur `main` (9e5a787, 2026-12-21)

- `lib/features/update/` (FT-115) : `UpdateChecker` compare le `tag_name` de
  `releases/latest` (API GitHub, sans clé) à `appVersion` ; `UpdateCubit`
  (état : la version à annoncer ou `null`), minuterie 24 h, version ignorée
  dans `update.json` (dossier de support) ; `UpdateBanner` (h 40,
  `InlineNotice`, croix « Ignorer cette version ») ; `ProcessUrlOpener`
  (`rundll32 url.dll,FileProtocolHandler`). Actif sous Windows seulement
  (FT-115, décision 5 : rien sur macOS, ni web ni mobile — **gardé**).
- Textes du bandeau en français et en anglais depuis FT-130
  (`SettingsStrings.updateAvailableLabel`, `updateDownloadLabel`,
  `updateDismissLabel`).
- Installeur `windows/installer/proxyforge.iss` (Inno Setup 6) : par
  utilisateur (`PrivilegesRequired=lowest`, `{autopf}` =
  `%LOCALAPPDATA%\Programs\proxyforge`, pas d'invite UAC), `AppId` fixe
  (remplacement sur place), `CloseApplications=yes`, **non signé**. Il
  efface `{app}\data\flutter_assets` et `{app}\engine` avant de copier.
  L'entrée `[Run]` qui relance l'app porte `postinstall skipifsilent` :
  **aucune relance après une installation silencieuse.**
- Publication : `.github/workflows/windows-release.yml` sur tag
  `v<version>` = version de `pubspec.yaml` ; la Release porte
  `proxyforge-<v>-windows-setup.exe`, la même sous le nom fixe
  `proxyforge-windows-setup.exe` (FT-110) et `proxyforge-<v>-windows.zip`.
- **Empreinte déjà publiée par GitHub** (lu le 2026-12-21 sur l'API publique,
  Release `v0.1.8`) : chaque fichier de `releases/latest` porte un champ
  `digest` (`sha256:b11e959b…6097f` pour l'installeur de 57 096 719 octets),
  calculé par GitHub au dépôt du fichier. La réponse que FT-115 lit déjà le
  contient : aucune requête de plus pour l'obtenir.
- Réglages (`settings.json`), version ignorée (`update.json`), Mes designs et
  caches sont dans les dossiers utilisateur (`path_provider`), hors du
  dossier du programme ; la place de la fenêtre est dans
  `HKCU\Software\proxyforge` (FT-120), gardée par une mise à jour.
  **Déduction** : l'installeur ne les touche pas. **À prouver sous Windows.**
- Le deck en cours (decklist, choix de l'Aperçu) n'est écrit nulle part
  entre deux lancements (lu dans `lib/features/forge/data/`, **déduction** :
  aucun magasin de session). Redémarrer l'app le perd, sauf export `.zip`
  (FT-121). D'où Q4.
- La forge a cinq phases (`ForgePhase.idle`, `running`, `done`, `failed`,
  `preview`) : l'app sait si une planche est en génération.

## Décision de Matéo (2026-12-21, à ne pas rouvrir)

**Installeur silencieux.** L'app télécharge elle-même l'installeur, vérifie
le fichier, le lance en silencieux, se ferme, et l'installeur la relance.
Écartés : bibliothèque de mise à jour (`auto_updater` / WinSparkle),
Microsoft Store.

## Questions pour Matéo — Q1 à Q7 tranchées le 2026-12-22

Réponse de Matéo : « Je valide tout » — chaque recommandation ci-dessous est
retenue. Q8 attend encore sa réponse.

### Q1 — Les états du bandeau (maquette)

Le bandeau passe de un état (« disponible ») à cinq ou six. C'est un
changement d'écran : design-freeze exige une maquette figée avant le code.
**Ce qu'il faut demander à Claude Design** : le prompt est prêt dans
`refs/maj-windows/PROMPT-CLAUDE-DESIGN-maj-windows.md`, à envoyer dans le
projet Claude Design de la maquette Forge (`refs/maquette`). Il demande, en
clair et en sombre, à 1280 × 720 et à la largeur minimale 800, en français
et en anglais :

| État | Quand | Ce qu'il montre (proposé) |
|------|-------|---------------------------|
| E1 Disponible | Version trouvée (FT-115) | « proxyforge 0.1.9 est disponible · **Mettre à jour** », croix « Ignorer cette version » |
| E2 Téléchargement | Après le clic | « Téléchargement de proxyforge 0.1.9… 42 % » + barre fine, « Annuler » |
| E3 Prêt | Fichier téléchargé et vérifié | « proxyforge 0.1.9 est prêt · **Redémarrer** » (et la variante bloquée de Q4) |
| E4 Échec | Téléchargement coupé, empreinte fausse, installeur non lancé | « La mise à jour n'a pas abouti · Réessayer · Télécharger l'installeur » |
| E5 Échec constaté au lancement | L'app redémarre encore dans l'ancienne version | « La mise à jour vers 0.1.9 n'a pas abouti · Réessayer · Télécharger l'installeur » |
| E6 Faite (optionnel) | Premier lancement de la nouvelle version | « proxyforge est à jour (0.1.9) », se ferme seul ou à la croix |
| E0 Portable | Version `.zip` (Q5) | Inchangé : bandeau FT-115 avec « Télécharger » |

**Recommandation** : envoyer le prompt tel quel ; garder E6 (sinon
l'utilisateur ne sait pas si la mise à jour a eu lieu) ; pas de fenêtre ni de
dialogue, tout tient dans le bandeau de 40.

### Q2 — Vérification du fichier téléchargé

**Recommandation** : empreinte **SHA-256 lue dans le champ `digest`** de
l'installeur versionné `proxyforge-<v>-windows-setup.exe`, dans la même
réponse `releases/latest` que la recherche, plus la taille (`size`). L'app
télécharge l'URL de ce fichier (pas le lien `latest/download`, qui peut
changer entre la recherche et le téléchargement), calcule le SHA-256 en
écrivant, et compare.

- Empreinte ou taille fausse : le fichier est effacé, **jamais lancé** ;
  état E4 ; « Réessayer » retélécharge ; le lien manuel reste proposé.
- Champ `digest` absent ou illisible (ancienne Release, API changée) :
  **pas de mise à jour automatique**, le bandeau reste celui de FT-115
  (« Télécharger » ouvre le navigateur). On ne lance jamais un fichier non
  vérifié.
- Variante écartée sauf avis contraire : publier en plus un fichier
  `…-setup.exe.sha256` par le workflow. Même niveau de confiance (même
  compte GitHub), une modification de workflow de plus.
- Limite à dire : l'empreinte protège d'un fichier coupé ou abîmé, pas d'un
  compte GitHub compromis. Seule une signature de code le ferait (hors
  périmètre, l'installeur reste non signé).

### Q3 — Les échecs

L'ancienne version doit rester utilisable et le lien manuel toujours
proposé. **Recommandation** :

| Échec | Ce qui se passe |
|-------|-----------------|
| Hors ligne, coupure, délai dépassé, disque plein | Fichier partiel effacé ; E4 ; l'app continue normalement |
| Empreinte ou taille fausse | Fichier effacé, non lancé ; E4 |
| L'installeur ne démarre pas (`Process.start` échoue) | L'app **ne se ferme pas** ; E4 |
| L'installeur échoue après la fermeture de l'app | Inno Setup annule ses copies (retour arrière documenté, **à prouver**) ; l'app n'est pas relancée ; au lancement suivant par l'utilisateur, l'app voit qu'elle est encore dans l'ancienne version alors qu'une mise à jour était en cours → E5 |
| L'app ne se relance pas après une installation réussie | L'utilisateur la relance depuis le menu Démarrer ; elle voit la nouvelle version → E6, fichiers de mise à jour effacés |
| Deux échecs de suite pour la même version | Plus de « Réessayer » pour cette version, seul le lien manuel (pas de boucle) |

Précision (2026-12-22) : « deux échecs » compte les **installations**
lancées pour une même version (`attempts` de `update.json`) et constatées
ratées au lancement (E5). Un échec de téléchargement (E4) se réessaie
toujours : il ne touche pas l'app installée.

Un journal Inno Setup (`/LOG=…`) est écrit à côté du fichier téléchargé, dans
le dossier de support de l'app, pour comprendre un échec ; il n'est jamais
affiché, effacé après une mise à jour réussie.

### Q4 — Le moment, et le travail en cours

**Recommandation (A)** : le clic sur « Mettre à jour » lance le
téléchargement **en arrière-plan** ; l'app reste utilisable. Quand le
fichier est prêt et vérifié (E3), c'est l'utilisateur qui clique
« Redémarrer ». Pendant une forge (`running`) et dans l'Aperçu (`preview`,
choix non enregistrés), « Redémarrer » est **indisponible** avec la raison
(« après la forge » / « exporte ou termine ton deck »), à dessiner dans la
maquette. Rien ne redémarre jamais tout seul.

Autres choix possibles :
- (B) Installation **au prochain lancement** : téléchargé maintenant,
  installé au démarrage suivant avant l'accueil. Rien n'est perdu, mais le
  démarrage est plus long et l'app « se ferme » sans qu'on l'ait demandé.
- (C) Installation **à la fermeture** : quand l'utilisateur ferme l'app,
  l'installeur part en silencieux, sans relance. Demande d'intercepter la
  fermeture de la fenêtre (non fait aujourd'hui).

Sous-question : dans l'Aperçu, bloquer (recommandé) ou permettre avec un
avertissement « tes choix seront perdus » ? → **bloquer** (retenu).

### Q5 — La version `.zip` portable

Elle n'a pas d'installeur ; l'installer à sa place mettrait une deuxième
copie dans `%LOCALAPPDATA%\Programs`. **Recommandation** : l'app se sait
portable quand `unins000.exe` (désinstalleur d'Inno Setup) est absent à côté
de `proxyforge.exe` ; elle garde alors **le bandeau FT-115 tel quel** (E0,
« Télécharger » ouvre le navigateur). Alternative : pour un portable, le
lien ouvre la page de la Release (installeur et `.zip`) plutôt que
l'installeur.

### Q6 — Exception réseau (confirmation)

AGENTS.md demande un accord pour tout service réseau autre que Scryfall.
FT-115 a ouvert `api.github.com` (lecture de la version). Le téléchargement
ajoute `github.com` et l'hôte où GitHub redirige les fichiers
(`release-assets.githubusercontent.com` ou `objects.githubusercontent.com`),
**pour le seul installeur, sur clic**. La décision du 2026-12-21 l'implique ;
**à confirmer** pour l'écrire dans AGENTS.md.

Même chose pour une dépendance : le SHA-256 se calcule avec `package:crypto`
(Dart), déjà dans `pubspec.lock` comme dépendance transitive (3.0.7, lu le
2026-12-21), à déclarer en direct dans `pubspec.yaml`. Aucune nouvelle
bibliothèque téléchargée. **Recommandation** : accepter les deux.

### Q7 — Copy

FT-115 interdisait « Mettre à jour » (l'app n'installait rien). Ce
n'est plus vrai : le libellé passe à **« Mettre à jour » / « Update »** pour
la version installée. Propositions (à ajuster sur la maquette) :

| Clé | Français | Anglais |
|-----|----------|---------|
| E1 action | Mettre à jour | Update |
| E2 | Téléchargement de proxyforge {v}… {p} % | Downloading proxyforge {v}… {p}% |
| E2 action | Annuler | Cancel |
| E3 | proxyforge {v} est prêt | proxyforge {v} is ready |
| E3 action | Redémarrer | Restart |
| E3 bloqué (forge) | Redémarrage possible à la fin de la forge | You can restart when the forge is done |
| E3 bloqué (Aperçu) | Exporte ou termine ton deck pour redémarrer | Export or finish your deck to restart |
| E4 | La mise à jour n'a pas abouti | The update didn't go through |
| E5 | La mise à jour vers {v} n'a pas abouti | The update to {v} didn't go through |
| E4/E5 actions | Réessayer · Télécharger l'installeur | Try again · Download the installer |
| E6 | proxyforge est à jour ({v}) | proxyforge is up to date ({v}) |

### Q8 — L'essai réel sous Windows, et comment ne rien publier de cassé

Trois points ne se prouvent que sous Windows : fermeture et relance après
une installation silencieuse ; pas d'alerte SmartScreen sur un installeur
téléchargé par l'app (**déduction** : un fichier écrit par l'app n'a pas la
« marque du Web » qu'un navigateur pose, que SmartScreen contrôle ; Smart
App Control, s'il est actif, bloquerait de toute façon un installeur non
signé) ; réglages, designs et cache intacts.

Une mise à jour ne se prouve qu'entre deux versions qui ont toutes deux le
code. **Proposition** :

1. **Essai automatique sur un vrai Windows de GitHub (sans publier)** : un
   job de workflow lancé à la main sur la branche installe en silencieux un
   installeur « N », écrit un `settings.json` témoin, lance l'installeur
   « N+1 » comme le ferait l'app (`/VERYSILENT … /RELAUNCH=1`), puis vérifie
   que `proxyforge.exe` tourne de nouveau, dans la nouvelle version, et que
   le témoin est intact. Prouve la relance et la survie des données, pas
   SmartScreen (pas de session interactive). Demande un push de
   `ft/maj-windows` (mot de Matéo).
2. **Essai à la main sur un PC Windows** : deux installeurs d'essai
   (versions 0.1.98 et 0.1.99, jamais taguées `v*`, donc jamais en Release
   « latest ») et une option d'essai
   `--dart-define=PROXYFORGE_UPDATE_FEED=<url>` qui remplace
   `releases/latest` par une réponse au même format (fichier servi en local
   sur le PC, ou pré-version GitHub). Prouve tout, SmartScreen compris.
3. Ensuite seulement, mise en ligne normale de la première version qui a le
   code ; la **première vraie mise à jour** sera celle d'après. Les
   utilisateurs actuels (≤ 0.1.8) installeront cette version à la main une
   fois (bandeau FT-115).

**Question à Matéo** : as-tu un PC Windows (le tien, un prêt, une machine
virtuelle) pour l'essai 2, et quand ? Sans PC, seul l'essai 1 est possible
et SmartScreen restera une déduction.

### Hors questions : specs actives

`specs/active/` de `main` contient encore FT-130 et FT-131 (fusionnées et
poussées, non closes). FT-135 s'y ajoute (précédent FT-115, décision 6).
Rien n'a été déplacé : leur rangement reste une décision de Matéo.

## Objectif

Sous Windows, version installée : un clic télécharge l'installeur de la
version trouvée, le vérifie, et, sur un second clic au moment choisi par
l'utilisateur, l'app lance l'installeur en silencieux, se ferme, et
l'installeur la relance dans la nouvelle version. Tout échec laisse
l'ancienne version utilisable et propose le lien manuel.

## Périmètre

- **Dedans** : `lib/features/update/` (source étendue aux fichiers de la
  Release, téléchargeur, lanceur d'installeur, état du cubit, bandeau) ;
  textes FR / EN dans `lib/l10n/` ; `windows/installer/proxyforge.iss`
  (relance sur paramètre `/RELAUNCH=1`) ; éventuellement
  `.github/workflows/windows-release.yml` (essai automatique de Q8) ;
  `AGENTS.md` (exception réseau) ; `agents/architecture/overview.md`.
- **Dehors** : macOS, Linux, web, mobile (FT-115, décision 5) ; signature de
  code ; Microsoft Store ; bibliothèque de mise à jour ; notes de version
  dans l'app ; mise à jour sans clic ; retour à une version précédente.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/done/FT-135-maj-windows.md` | Source de vérité |
| 2 | Demande produit | Décision de Matéo du 2026-12-21 (installeur silencieux) et réponses à Q1–Q8 | Intention |
| 3 | UX | Design system Forge (pas de maquette, décision du 2026-12-22), charte `refs/maquette` | Contrat UI ci-dessous |
| 4 | Précédent | `specs/done/FT-115-recherche-maj.md` | Bandeau, source, version ignorée |

## Référence design canonique

**Pas de maquette** — décision de Matéo du 2026-12-22 : « oublie claude
design, pour un simple bandeau, fais le seul, inspire toi du design system de
l'app ». Même démarche que FT-115 (décision 2). Le prompt Claude Design et
`BLOCKED.md` sont retirés de `refs/maj-windows/`. Références reprises :

| Élément | Référence | Usage |
|---------|-----------|-------|
| Bandeau | `UpdateBanner` (FT-115) : h 40, fond `sf`, filet bas `bd`, marges 24 (80 à gauche sous macOS), croix 32 × 32 | Tel quel pour tous les états |
| Ligne de message | `InlineNotice` (FT-092, `refs/maquette` p. 2, R2 et X1) : icône 16, texte 14 `fg1`, « · » `fg3`, lien souligné, rétrécit au lieu de couper | E0, E1 tels quels ; même tracé, plusieurs liens et autre icône pour E2 à E6 |
| Progression | Bandeau d'import d'un deck (FT-121, `web_home_view.dart`) : barre de 3 collée au bord bas, `pr` sur fond transparent | E2, avec la valeur |
| Couleurs d'état | Charte Forge : `wa` à vérifier, `er` bloquant, `ok` réussi | Icônes |

Validation : captures des états en français et en anglais, clair et sombre,
1280 et 800 de large, dans `refs/maj-windows/qa/`, soumises à Matéo.

## Contrat UI / copy / responsive

Forme commune : celle de FT-115 (place, hauteur, fond, filet, marges, page
dessous sans recouvrement, rien sans état à montrer). La ligne de message
occupe la largeur moins la croix ; faute de place elle rétrécit (jamais de
coupure). Sans croix, aucune place réservée à droite.

| État | Icône 16 | Texte | Liens (soulignés, `fg1`) | Croix (info-bulle) |
|------|----------|-------|---------------------------|--------------------|
| E0 Disponible, portable ou sans installeur vérifiable | alerte `wa` | « proxyforge 0.1.9 est disponible » | « Télécharger » : ouvre le navigateur, le bandeau reste | « Ignorer cette version » |
| E1 Disponible, installée | alerte `wa` | « proxyforge 0.1.9 est disponible » | « Mettre à jour » : lance le téléchargement | « Ignorer cette version » |
| E2 Téléchargement | téléchargement `fg2` | « Téléchargement de proxyforge 0.1.9… 42 % » | « Annuler » | aucune |
| E3 Prêt | coche cerclée `ok` | « proxyforge 0.1.9 est prêt » | « Redémarrer » | aucune |
| E3 bloqué (forge en cours) | coche cerclée `ok` | « proxyforge 0.1.9 est prêt » | aucun : à la place, « Redémarrage possible à la fin de la forge » en `fg3`, non souligné | aucune |
| E3 bloqué (Aperçu) | coche cerclée `ok` | idem | aucun : « Exporte ou termine ton deck pour redémarrer » en `fg3` | aucune |
| E4 Échec | alerte `er` | « La mise à jour n'a pas abouti » | « Réessayer » (si possible) · « Télécharger l'installeur » | « Masquer » : disparaît pour la session |
| E5 Échec constaté au lancement | alerte `er` | « La mise à jour vers 0.1.9 n'a pas abouti » | idem | « Masquer » : disparaît et n'est plus montré aux lancements suivants |
| E6 À jour | coche cerclée `ok` | « proxyforge est à jour (0.1.9) » | aucun | « Masquer » |

E2 : barre de progression de 3 collée au bord bas du bandeau, `pr` sur fond
transparent, valeur = le pourcentage. Pourcentage écrit comme ailleurs
(`percentText` : « 42 % », « 42% »).

| Clé | Rôle |
|-----|------|
| `UpdateKeys.banner`, `notice`, `dismiss` | Bandeau, ligne (E0/E1 : `InlineNotice`), croix (tous états qui en ont une) |
| `UpdateKeys.progress` | Barre de E2 |
| `UpdateKeys.blocked` | Raison du blocage en E3 |

### Copy

| Clé | Français | Anglais |
|-----|----------|---------|
| Disponible | proxyforge {v} est disponible | proxyforge {v} is available |
| Télécharger (E0) | Télécharger | Download |
| Ignorer (croix E0/E1) | Ignorer cette version | Skip this version |
| Mettre à jour (E1) | Mettre à jour | Update |
| E2 | Téléchargement de proxyforge {v}… {p} | Downloading proxyforge {v}… {p} |
| Annuler | Annuler | Cancel |
| E3 | proxyforge {v} est prêt | proxyforge {v} is ready |
| Redémarrer | Redémarrer | Restart |
| Bloqué (forge) | Redémarrage possible à la fin de la forge | You can restart when the forge is done |
| Bloqué (Aperçu) | Exporte ou termine ton deck pour redémarrer | Export or finish your deck to restart |
| E4 | La mise à jour n'a pas abouti | The update didn't go through |
| E5 | La mise à jour vers {v} n'a pas abouti | The update to {v} didn't go through |
| Réessayer | Réessayer | Try again |
| Lien manuel | Télécharger l'installeur | Download the installer |
| E6 | proxyforge est à jour ({v}) | proxyforge is up to date ({v}) |
| Masquer (croix E4–E6) | Masquer | Hide |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « Télécharger » pour la version installée | L'app fait la mise à jour | « Mettre à jour » |
| Message technique (code de sortie, empreinte, chemin du journal) | Illisible | E4 / E5 |
| « Redémarrage automatique », compte à rebours | Rien ne redémarre seul | « Redémarrer » sur clic |

## Invariants de cohérence

- Le démarrage n'attend jamais GitHub (FT-115, AC-9).
- Aucun fichier n'est lancé sans empreinte SHA-256 et taille vérifiées.
- L'app ne se ferme qu'après le démarrage réussi de l'installeur.
- Rien ne redémarre sans un clic de l'utilisateur.
- Tout état d'échec garde le lien manuel.
- macOS, Linux, web et mobile : inchangés, aucune requête.
- Dépendances : voir Q6 (`package:crypto`, déjà dans le lock en
  transitif, à passer en direct sur accord).

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| Installation | type | Installée (`unins000.exe` à côté de l'exe) | Mise à jour en un clic | `install_kind_test` |
| Installation | type | Portable (pas de `unins000.exe`) | Bandeau FT-115 (Q5) | `install_kind_test` |
| Release | fichier | `proxyforge-<v>-windows-setup.exe` présent avec `digest` `sha256:` et `size` | Téléchargeable | `github_release_source_test` |
| Release | fichier | absent, `digest` absent ou d'un autre algorithme | Pas de mise à jour auto : FT-115 | `github_release_source_test` |
| Téléchargement | issue | complet, empreinte et taille justes | E3 | `installer_downloader_test` |
| Téléchargement | issue | coupé, délai, statut ≠ 200, disque | E4, fichier effacé | `installer_downloader_test` |
| Téléchargement | issue | empreinte ou taille fausse | E4, fichier effacé, jamais lancé | `installer_downloader_test` |
| Téléchargement | issue | annulé | E1, fichier effacé | `update_cubit_test` |
| Lancement | issue | installeur démarré | L'app se ferme | `update_cubit_test` |
| Lancement | issue | `Process.start` échoue | E4, l'app reste | `update_cubit_test` |
| Lancement suivant | version | = version en cours de mise à jour | E6, fichiers effacés | `update_cubit_test` |
| Lancement suivant | version | < version en cours de mise à jour | E5 | `update_cubit_test` |
| Forge | phase | `running`, `preview` | « Redémarrer » indisponible (Q4) | `update_banner_test` |
| Forge | phase | `idle`, `done`, `failed` | « Redémarrer » disponible | `update_banner_test` |

## Persistance / offline

| Flux | Stockage | Succès | Échec | Notes |
|------|----------|--------|-------|-------|
| Mise à jour en cours | `update.json` (FT-115) étendu : `{"dismissed":…, "pending":"0.1.9", "attempts":1}` | Écrit avant de lancer l'installeur ; lu au lancement suivant | Illisible : aucune mise à jour en cours | Relecture d'un fichier FT-115 sans `pending` |
| Installeur téléchargé | `<support>/updates/proxyforge-<v>-windows-setup.exe` (`.part` pendant l'écriture, renommé une fois vérifié) | Effacé au lancement de la nouvelle version | Effacé sur toute erreur | Jamais dans le dossier du programme |
| Journal | `<support>/updates/install-<v>.log` (`/LOG=`) | Effacé après succès | Gardé après échec | Jamais affiché |
| Hors ligne | — | — | E4 sur clic ; la recherche reste silencieuse (FT-115) | — |

## Ligne de commande de l'installeur (proposée, à prouver)

```
proxyforge-<v>-windows-setup.exe /VERYSILENT /SUPPRESSMSGBOXES /NORESTART
  /CLOSEAPPLICATIONS /RELAUNCH=1 /LOG="<support>\updates\install-<v>.log"
```

Lancé détaché (`ProcessStartMode.detached`), puis l'app se ferme. Dans
`proxyforge.iss`, une seconde entrée `[Run]` relance l'app seulement quand
`{param:RELAUNCH|0}` vaut `1` (fonction `[Code]`), pour ne pas relancer une
installation silencieuse faite par un administrateur. L'entrée
`postinstall skipifsilent` actuelle reste pour l'assistant normal. Options
tirées de la documentation d'Inno Setup, **non essayées**.

## Critères d'acceptation

AC-11 attend le mot de Matéo (push) ; AC-12 attend un PC Windows.

- [x] AC-1 Source : la recherche renvoie la version, l'URL, la taille et le
      SHA-256 de `proxyforge-<v>-windows-setup.exe` ; sans fichier ou sans
      `digest` `sha256:` valable, pas de mise à jour automatique.
- [x] AC-2 Type d'installation : installée si `unins000.exe` est à côté de
      l'exe, portable sinon ; portable → bandeau FT-115 inchangé.
- [x] AC-3 Téléchargement : écrit en `.part`, SHA-256 et taille vérifiés,
      renommé seulement si justes ; progression émise ; annulable.
- [x] AC-4 Échecs du téléchargement (coupure, délai, statut, disque,
      empreinte, taille) : fichier effacé, jamais lancé, E4, lien manuel.
- [x] AC-5 Lancement : installeur démarré détaché avec la ligne de commande
      ci-dessus, `pending` écrit avant ; l'app se ferme seulement si le
      démarrage a réussi, sinon E4.
- [x] AC-6 Moment (selon Q4) : rien ne redémarre sans clic ; « Redémarrer »
      indisponible pendant `running` (et `preview`).
- [x] AC-7 Lancement suivant : nouvelle version → E6 et ménage ; même
      version qu'avant → E5 ; deux échecs → lien manuel seul.
- [ ] AC-8 Installeur : relance de l'app sur `/RELAUNCH=1` seulement ;
      assistant normal inchangé.
- [x] AC-9 Bandeau : états E0 à E6 conformes au contrat UI, en français et
      en anglais, clair et sombre, 800 à 1280+, validés par Matéo sur
      captures ; « Masquer » sur E4 à E6.
- [x] AC-10 Plateformes : macOS, Linux, web, mobile inchangés.
- [x] AC-11 Essai automatique sous Windows (Q8.1) : relance et données
      intactes, preuve du run.
- [ ] AC-12 Essai réel sous Windows (Q8.2) : mise à jour 0.1.98 → 0.1.99
      par le bouton, relance, pas d'alerte SmartScreen, réglages, designs et
      cache intacts ; captures dans `refs/maj-windows/qa/`.
- [x] AC-13 Qualité : format ; analyse sans erreur ni avertissement ; suite
      verte (hors « AC-7 Kill », rouge connu sur `main`).

## Cible de convergence

```
lib/features/update/
├── domain/
│   ├── app_version.dart                 # inchangé
│   ├── release_info.dart                # PublishedRelease, ReleaseAsset, InstallerAsset, ReleaseInfo
│   ├── install_kind.dart                # installée / portable (unins000.exe)
│   ├── installer_arguments.dart         # ligne de commande silencieuse
│   ├── update_record.dart               # dismissed, pending, attempts
│   ├── update_checker.dart              # renvoie ReleaseInfo (version + installeur vérifiable)
│   └── ports/
│       ├── release_source.dart          # Future<PublishedRelease?> latest()
│       ├── update_store.dart            # remplace dismissed_version_store.dart
│       ├── update_files.dart            # dossier updates/ : installeur, journal, ménage
│       ├── installer_downloader.dart    # .part, progression, annulation, SHA-256
│       ├── installer_launcher.dart      # démarre l'installeur détaché
│       ├── app_exit.dart                # ferme l'app
│       └── url_opener.dart              # inchangé (lien manuel)
├── data/
│   ├── github_release_source.dart       # + assets[].name / size / digest / browser_download_url
│   ├── json_update_store.dart           # update.json étendu (remplace json_dismissed_version_store.dart)
│   ├── dir_update_files.dart
│   ├── http_installer_downloader.dart   # http.Client injecté, package:crypto
│   ├── process_installer_launcher.dart  # Process.start injecté, mode détaché
│   ├── process_app_exit.dart            # exit(0)
│   └── process_url_opener.dart          # inchangé
├── presentation/
│   ├── update_state.dart                # UpdateIdle, Available, Downloading, Ready, Failed, Done
│   ├── update_cubit.dart                # start, update, cancel, restart, dismiss, acknowledge, download
│   ├── restart_block.dart               # ForgePhase → raison de blocage
│   └── update_banner.dart               # en attendant la maquette : rendu FT-115 pour « disponible », rien d'autre
└── update_root.dart                     # type d'installation + câblage
```

Tant que la maquette manque, le bandeau garde son rendu et son action
FT-115 (« Télécharger » ouvre le navigateur) : rien de visible ne change, et
aucune installation ne peut partir (`update()` et `restart()` ne sont
appelés par aucun écran).

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé tel quel / étendu / aucun |
|-----------|-----------|--------------------------------------|
| Recherche, version ignorée, bandeau | FT-115 (`lib/features/update/`) | Étendu |
| Écriture `.part` puis renommage | `json_dismissed_version_store.dart`, `json_settings_store.dart` | Même forme |
| Processus injecté | `process_url_opener.dart`, `process_upscale_runner.dart` | Même forme |
| Client HTTP injecté | `github_release_source.dart` | Étendu |
| Installeur | `windows/installer/proxyforge.iss` (FT-083) | Étendu (relance sur paramètre) |
| Script de référence | `proxyforge.py` | Aucun : pas de mise à jour dans le script (ajout, pas un écart) |

## Scénarios BDD de cadrage

Domaine seulement à ce stade ; la présentation suit la maquette.

```gherkin
Feature: Mise à jour Windows en un clic

  Scenario: AC-1 - Installeur de la Release avec son empreinte
    Given releases/latest « v0.1.9 » avec proxyforge-0.1.9-windows-setup.exe, size 57096719, digest « sha256:b11e… »
    When la recherche tourne dans l'app 0.1.8
    Then elle renvoie 0.1.9, l'URL du fichier, la taille et l'empreinte

  Scenario: AC-1 - Sans empreinte, pas de mise à jour automatique
    Given le fichier de l'installeur sans champ digest
    When la recherche tourne
    Then la version est annoncée sans mise à jour automatique (bandeau FT-115)

  Scenario: AC-4 - Empreinte fausse
    Given un téléchargement complet dont le SHA-256 diffère du digest
    When la vérification se termine
    Then le fichier est effacé, l'installeur n'est jamais lancé, l'état est « échec »

  Scenario: AC-5 - L'installeur ne démarre pas
    Given un installeur vérifié et un lanceur qui échoue
    When l'utilisateur clique « Redémarrer »
    Then l'app ne se ferme pas et l'état est « échec »

  Scenario: AC-7 - Échec constaté au lancement
    Given update.json avec pending 0.1.9 et l'app en 0.1.8
    When l'app démarre
    Then l'état est « la mise à jour vers 0.1.9 n'a pas abouti »
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `github_release_source.dart` | données | `data/github_release_source_test.dart` | AC-3 FT-115 gardés ; fichiers, taille, `digest` ; `digest` absent, autre algorithme, mal formé |
| `release_info.dart`, `update_checker.dart` | domaine | `domain/update_checker_test.dart` | AC-1 FT-115 gardés ; installeur trouvé par son nom versionné ; sans fichier, sans empreinte, URL non https ou hors `github.com` → pas d'automatique |
| `install_kind.dart` | domaine | `domain/install_kind_test.dart` | AC-2 |
| `installer_arguments.dart` | domaine | `domain/installer_arguments_test.dart` | AC-5 arguments exacts |
| `update_record.dart`, `json_update_store.dart` | données | `data/json_update_store_test.dart` | FT-115 gardés ; `pending`, `attempts` ; fichier FT-115 relu |
| `dir_update_files.dart` | données | `data/dir_update_files_test.dart` | chemins, ménage |
| `http_installer_downloader.dart` | données | `data/http_installer_downloader_test.dart` | AC-3, AC-4 |
| `process_installer_launcher.dart` | données | `data/process_installer_launcher_test.dart` | AC-5 détaché, erreur remontée |
| `update_cubit.dart`, `update_state.dart` | présentation | `presentation/update_cubit_test.dart` | FT-115 gardés ; AC-3 à AC-7 |
| `restart_block.dart` | présentation | `presentation/restart_block_test.dart` | AC-6 (logique) |
| `update_banner.dart` | présentation | `presentation/update_banner_test.dart` | FT-115 gardés ; autres états sans bandeau en attendant la maquette |
| `proxyforge.iss` | installeur | `test/windows/installer_relaunch_test.dart` | AC-8 (texte) |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-12-21 | FT-115 : « l'app ne télécharge et n'installe rien », « Mettre à jour » interdit | L'app télécharge, vérifie et lance l'installeur (décision de Matéo) | Copy, périmètre réseau, installeur |
| 2026-12-22 | FT-091 liste A (orange réservé) sans le bandeau de mise à jour | `update_banner.dart` ajouté à la liste A pour la barre de E2 en `pr` (précédents FT-121, FT-128) | `forge_tokens_guard_test` |
| 2026-12-22 | Maquette Claude Design (Q1) | Bandeau dessiné d'après le design system (décision de Matéo) | Référence design, contrat UI, `refs/maj-windows` |
| 2026-12-22 | FT-115 : état du cubit = `AppVersion?` ; `DismissedVersionStore` | État scellé `UpdateState` ; `UpdateStore` (`update.json` étendu, même fichier) | Tests FT-115 réécrits sur le nouvel état, mêmes assertions |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Installeur non signé | Empreinte SHA-256 de GitHub | Signature de code (hors périmètre) | — |
| AC-8 : assistant normal (installation à la main) pas revu depuis l'ajout de `/RELAUNCH` ; la relance, elle, est prouvée par AC-11 | lecture du script, `installer_relaunch_test.dart` | installation à la main sur un PC Windows | — |
| AC-12 : essai réel sous Windows non fait (SmartScreen, parcours du bouton) | essai automatique, 27 vérifications sur 27 (AC-11) | sur un PC, à la première version après 0.1.10 | — |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze` (0 erreur, 0 avertissement)
- [x] `flutter test` (tout vert hors « AC-7 Kill », instable, connu sur `main`)
- [x] Design : pas de maquette (décision de Matéo), captures validées
- [x] Essai automatique Windows (AC-11)
- [ ] Essai réel Windows (AC-12) : pas de PC, inscrit en dette
- [x] QA exécutée, sauf AC-12 et l'assistant d'AC-8 (en dette)

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-12-22 | En attente | AC-12 (essai à la main sur un PC Windows : SmartScreen, parcours réel du bouton) ; GO de Matéo | 6a50a87 + ce commit |
| 2026-12-24 | **Clos sur la décision de Matéo**, en ligne depuis la v0.1.10 (2026-12-23) : analyse 0 erreur, 0 avertissement ; suite 4 260 verts | AC-8 (assistant) et AC-12 en dette | fc07d95 |

## Réalisation (2026-12-22, partie sans écran)

- Domaine, données, cubit et installeur codés ; le bandeau garde son rendu
  et son action FT-115 (seul « disponible » s'affiche) : rien de visible ne
  change, aucune installation ne peut partir tant que la maquette n'est pas
  codée.
- Cochés : AC-1 à AC-5, AC-7, AC-10 (tests). AC-6 : logique seule
  (`restart_block_test`), écran à venir. AC-8 : script de l'installeur
  vérifié par lecture (`test/windows/installer_relaunch_test.dart`),
  **jamais compilé ni exécuté** (Inno Setup absent du Mac) : preuve par
  AC-11 / AC-12. AC-9 : maquette attendue. AC-11, AC-12 : Q8 ouverte.
- Recherche réelle (2026-12-22, `dart run tool/qa/ft115_live_check.dart
  0.1.7`) : Release `v0.1.9`, installeur retenu
  `proxyforge-0.1.9-windows-setup.exe`, 57 161 143 octets, SHA-256
  `8b2cc7fe…03144`, adresse `https://github.com/MateoTh/proxyForge/
  releases/download/v0.1.9/…`. Le téléchargement réel n'a pas été fait.
- Écarts au plan : `UpdateCubit.recheck()` public (appelé par la minuterie,
  testé) ; un échec constaté au lancement ne propose « Réessayer » qu'une
  fois la recherche revenue avec un installeur vérifiable (sinon lien
  manuel seul) ; une version publiée depuis l'échec se réessaie même après
  deux échecs de la précédente.
- Preuves : `dart format` sans changement ; `flutter analyze` 0 erreur,
  0 avertissement (225 infos, `main` en a davantage) ; `flutter test` 3501
  verts, 0 rouge (« AC-7 Kill », instable, est passé cette fois).

## Réalisation (2026-12-22, bandeau)

- États E0 à E6 codés selon le contrat UI (`update_banner.dart` : ligne au
  tracé d'`InlineNotice`, croix « Ignorer cette version » ou « Masquer »,
  barre de 3 en `pr` au bord bas pendant le téléchargement, raison du
  blocage en `fg3` selon la phase de la forge) ; « Masquer » dans le cubit
  (échec constaté au lancement : la mise à jour en cours est oubliée).
- Défaut vu sur la première série de captures (ligne collée en haut du
  bandeau), corrigé et couvert par un test (ligne centrée, à 24 du bord).
- Captures : `refs/maj-windows/qa/` (48 PNG + `index.html`) : dix états, FR
  et EN, clair et sombre, 1280 × 720, plus 800 × 600 pour les textes longs ;
  outil `tool/qa/ft135_bandeau_captures_test.dart`. **Validées par Matéo**
  le 2026-12-22 (« Captures validées ») : AC-9 coché.
- AC-6 coché (logique et écran). AC-9 en attente de la validation.
- Essai automatique (AC-11) prêt : `.github/workflows/windows-update-test.yml`
  et `tool/qa/ft135_update_test.ps1`, jamais exécutés (push à autoriser).
- Preuves : format sans changement ; analyse 0 erreur, 0 avertissement ;
  suite : tout vert sauf « AC-7 Kill » (`process_upscale_runner_test`,
  instable, déjà relevé sur `main`).

## Essai automatique sous Windows (AC-11, 2026-12-22)

Branche poussée sur le mot de Matéo (« Pousse la branche »). Workflow
« Windows update test », runner `windows-latest` :

| Run | Commit | Issue |
|-----|--------|-------|
| 51029860034 | 6c27cf4 | Échec **du script** après l'installation de 0.1.98 (en mode strict, `.Count` sur une liste vide) ; installation silencieuse code 0, version 0.1.98, `unins000.exe` présent |
| 51031690046 | f3c4e3c | Vert : aucune vérification en échec (détail masqué par la limite de 10 annotations de GitHub) |
| 51033269779 | 99ad473 | Vert, **27 / 27** vérifications lues dans le bilan |

Prouvé sur un vrai Windows :
- installation silencieuse sans `/RELAUNCH` : l'app ne démarre pas ;
  `unins000.exe` est à côté de l'exe (détection « installée ») ;
- au premier lancement, l'app écrit `settings.json` dans
  `%APPDATA%\dev.thiebaultmateo\proxyforge` ;
- mise à jour 0.1.98 → 0.1.99 avec les arguments de l'app, app fermée
  juste après le démarrage de l'installeur : code 0, 0.1.99 installée,
  journal écrit dans un dossier dont le nom contient un espace, **app
  relancée par l'installeur** ;
- même mise à jour avec l'app laissée ouverte : l'installeur la ferme
  puis la relance ;
- après chaque mise à jour : `settings.json` identique, témoins de
  `%APPDATA%` (racine et `designs\`) et de `%LOCALAPPDATA%` intacts, clé
  `HKCU\Software\proxyforge` intacte ;
- installation silencieuse sans `/RELAUNCH` sur une app installée : pas de
  relance.

Limites : les deux installeurs contiennent le même binaire (seule la
version de l'installeur change) : le parcours du bouton dans l'app
(téléchargement réel, `restart()`) n'est pas exercé ici ; pas de session
interactive ordinaire, donc **SmartScreen non prouvé** (reste AC-12, sur
un PC).

## Fusion (2026-12-22)

Sur le mot de Matéo (« Fusionne dans main »), sans attendre AC-12 :
`main` (06a989a) intégrée d'abord dans `ft/maj-windows` (e698d6b, conflits
des textes des Réglages réglés en gardant les deux ajouts ; analyse 0
erreur, 0 avertissement ; suite 3653 verts), puis fusion dans `main`
(70b5401, même arbre). **Non poussé.** Spec gardée dans `specs/active` :
AC-12 (essai à la main sur un PC Windows : SmartScreen, parcours réel du
bouton) reste à faire ; la clôture est une décision de Matéo.

À savoir pour la mise en ligne : la première version qui contient FT-135
s'installe encore à la main (bandeau FT-115 des versions ≤ 0.1.9) ; la
première mise à jour en un clic sera celle d'après.

## Hors scope

macOS (le `.dmg` n'a aucune recherche de mise à jour), web, mobile,
signature, Store, bibliothèque de mise à jour, mise à jour sans clic,
retour arrière vers une version précédente, notes de version.

## Artefacts temporaires

- `refs/maj-windows/` : prompt de maquette, puis maquette importée et
  captures de QA.
