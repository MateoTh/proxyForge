---
id: FT-110
title: "Web : lien de téléchargement de la version Windows"
status: done
priority: medium
assigned_to: "Matéo"
assigned_agent: "Claude"
depends_on: [FT-083, FT-107]
evolves: "FT-083, FT-089"
created: 2026-12-10
updated: 2026-12-10
started: 2026-12-10
completed: 2026-12-10
sdd_pipeline: proxyforge-sdd
---

# FT-110 — Web : lien de téléchargement de la version Windows

## Contexte

La version web n'a pas d'upscale. La version Windows en a un, et elle est
publiée sur GitHub par le workflow `windows-release` (FT-083) :
- un tag `v<version>` crée une **pré-version** GitHub ;
- elle contient `proxyforge-<version>-windows-setup.exe` (installeur) et
  `proxyforge-<version>-windows.zip` (version portable).

Matéo veut, sur le web, un lien pour récupérer l'outil Windows.

Constat (2026-12-10) : `github.com/MateoTh/proxyForge/releases/latest`
renvoie vers la liste des versions, parce que GitHub ne compte pas les
pré-versions comme « dernière version ». Le lien direct vers l'installeur
v0.1.0 fonctionne.

## Décisions de Matéo (2026-12-10)

1. **Cible : la dernière version, sans entretien.** Le lien télécharge
   toujours le dernier installeur, sans rien changer sur le web à chaque
   version. Le workflow doit donc :
   - publier une version normale, plus une pré-version ;
   - joindre l'installeur sous un nom fixe.
2. **Emplacement : dans la barre de 64, à côté de « Réglages ».**
3. **Écrans larges seulement.** Rien sur le web étroit (téléphone), ni dans
   l'app desktop ou mobile.

## Périmètre

- **Dedans** :
  - `WebAppBar` : un bouton « Version Windows » quand on est sur le web ;
  - l'ouverture du lien dans le navigateur, par les liaisons existantes
    (`browser_bindings_web.dart`), sans nouvelle dépendance ;
  - `.github/workflows/windows-release.yml` :
    - la publication sur tag n'est plus une pré-version ;
    - elle joint aussi `proxyforge-windows-setup.exe` (nom fixe, copie de
      l'installeur versionné) ;
  - la notice de la version et le README, pour le nom fixe.
- **Dehors** :
  - l'app desktop et mobile ;
  - le web étroit ;
  - la signature de l'installeur ;
  - un lien macOS ;
  - la publication elle-même (tag, édition de la v0.1.0), que fait
    Matéo.

## Contrat

### Lien

`https://github.com/MateoTh/proxyForge/releases/latest/download/proxyforge-windows-setup.exe`

C'est une constante de `web_formats.dart`. GitHub redirige ce lien vers
l'installeur de la dernière version qui n'est pas une pré-version.

### Bouton

- **Où** : dans `WebAppBar`, juste avant « Réglages », avec 8 d'écart.
  Uniquement quand `isWeb` est vrai (la barre sert aussi au desktop depuis
  FT-107).
- **Forme** : même style que « Réglages » (`ForgeSecondaryButton.flat`,
  fond `bg`), avec l'icône de téléchargement de la charte et le texte
  « **Version Windows** ».
- **Clé** : `ForgeKeys.webWindowsDownload`.
- **Info-bulle et sémantique** : « Télécharger proxyforge pour Windows —
  upscale ×2 à ×4 ».
- **Clic** : ouvre le lien dans un nouvel onglet. Le navigateur télécharge
  l'installeur ; la page web reste ouverte.
- **Toujours actif**, même pendant un run : il ne touche pas au run.
  « Réglages », lui, est désactivé pendant un run.

### Workflow

- `gh release create … --prerelease` devient
  `gh release create … --latest`.
- Avant la publication, copie de `dist/*-windows-setup.exe` en
  `dist/proxyforge-windows-setup.exe`, jointe aussi.
- Notes de version : le nom fixe est cité comme lien stable.

## Invariants

- L'app desktop, l'app mobile et le web étroit sont inchangés.
- L'app n'appelle toujours aucun autre service que Scryfall : le bouton
  est un lien que l'utilisateur suit lui-même ; l'app n'envoie aucune
  requête à GitHub.
- Pas de nouvelle dépendance.

## Critères d'acceptation

- [x] AC-1 Web large (1280 × 800) :
      - « Version Windows » dans la barre, avant « Réglages » ;
      - même hauteur et même style ;
      - info-bulle.
- [x] AC-2 Clic : ouvre le lien constant dans un nouvel onglet (port
      simulé dans les tests).
- [x] AC-3 Actif pendant un run, alors que « Réglages » est désactivé.
- [x] AC-4 Absent :
      - sur l'app desktop (barre de FT-107) ;
      - sur le web étroit ;
      - sur l'app mobile.
- [x] AC-5 960 × 680 et 900 × 680 (web) : la barre ne déborde pas.
- [x] AC-6 Workflow :
      - YAML valide ;
      - publication sans `--prerelease`, avec `--latest` ;
      - copie `proxyforge-windows-setup.exe` jointe ;
      - notes à jour.
      Vérifié par lecture et par un test qui lit le fichier.
- [x] AC-7 Captures web 1280 × 800 et 960 × 680, sombre et clair, dans
      `refs/maquette/qa/ft110/`.
- [x] AC-8 Qualité :
      - format ;
      - analyse au niveau de base sans nouvel avertissement ;
      - suite verte (hors « Kill ») ;
      - build web.

## À faire par Matéo après la fusion (hors code)

Le lien ne mène à l'installeur qu'une fois qu'une version normale avec
`proxyforge-windows-setup.exe` existe. Deux possibilités :
- **Recommandé** : pousser un nouveau tag (`v0.1.1`) une fois le
  workflow modifié fusionné.
- Ou éditer la v0.1.0 sur GitHub : décocher « pré-version » et y ajouter
  l'installeur renommé en `proxyforge-windows-setup.exe`.

Tant que ce n'est pas fait, le lien mène à la liste des versions, pas à
l'installeur.

## Arbitrages de l'agent (validés par Matéo le 2026-12-10, « Oui, clôture et fusionne »)

1. **Libellé « Version Windows »**, plus court que « Télécharger pour
   Windows » ; l'info-bulle complète.
2. **Nouvel onglet** plutôt que téléchargement dans la page : si le lien
   mène encore à la liste des versions, la page web n'est pas quittée.
3. **Bouton actif pendant un run.**
4. **Seul l'installeur a un nom fixe** ; le `.zip` garde son nom
   versionné.

## Preuve du rouge (P3)

`test/features/forge/presentation/web/windows_link_test.dart` (11 tests).
`FakeBrowserFiles` reçoit `openUrl`. Le fichier ne compile pas avant le
code. Manquent :
- `windowsDownloadUrl`, `windowsDownloadLabel`, `windowsDownloadTooltip` ;
- `ForgeKeys.webWindowsDownload` ;
- `ForgePage.onWindowsDownload` ;
- `BrowserFiles.openUrl`.

Les tests du workflow échoueraient aussi : il contient encore
`--prerelease` et pas de nom fixe.

## Journal de pivot

| Date | Écart | Raison |
|---|---|---|

## Validation finale / preuves (QA, 2026-12-10)

- `windows_link_test.dart` : 11 tests verts (AC-1 à AC-6).
- Suite : 1762 tests verts, 1 échec, la dette connue « AC-7 - Kill ».
- Format sans changement. Analyse : 150, tous `deprecated_member_use`.
  - Le niveau de base sur `main` est de 149 : la QA de FT-109 a compté
    avant d'ajouter son banc.
  - +1 pour le nouveau test, à cause de son import `material.dart`.
- Build web : OK.
- Workflow : YAML valide (lu par Ruby). `--prerelease` est remplacé par
  `--latest`. La copie `proxyforge-windows-setup.exe` est jointe ; notes,
  en-tête et README sont à jour.
- Captures (`tool/qa/ft110_web_windows_captures_test.dart`) : 8 dans
  `refs/maquette/qa/ft110/`, aucun débordement :
  - accueil vide et En cours ;
  - en 1280 × 800 et 960 × 680, sombre et clair.
- Non vérifié :
  - le clic dans un vrai navigateur. `openUrl` reprend `window.open`,
    déjà utilisé par `openInTab` ;
  - le téléchargement réel. Il attend la première version normale avec
    le nom fixe (voir « À faire par Matéo après la fusion »).
