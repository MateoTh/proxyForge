# proxyforge — plan de mise en prod desktop (macOS + Windows)

Note de cadrage (2026-09-10). Objectif : passer proxyforge de « fonctionne sur
la machine de dev » à **produit desktop distribuable et vendable**, macOS +
Windows, sans réarchitecture. Chaque phase codable donnera lieu à sa propre
spec `FT-xxx` au moment de l'ouvrir ; ce document est la carte, pas une spec.

Modèle retenu : **licence unique desktop** (l'upscale tourne sur la machine du
client → **0 $ d'infra récurrente**). Le backend GPU (web/mobile, abonnement)
est hors de ce plan. Rappel coûts : frais fixes annuels ≈ Apple Developer
99 $/an + certificat Windows ~100–400 $/an (ou Azure Trusted Signing ~10 $/mois)
+ ~5 % de commission vendeur. Variable ≈ 0.

## État de départ (vérifié dans le repo)

- App Flutter macOS + Windows, sandbox macOS **activée**
  (`Release.entitlements` : app-sandbox, network.client, files.user-selected).
- Moteur `upscayl-bin` embarqué : macOS via build phase Xcode
  (`Contents/Helpers/upscayl-bin` + `Resources/engine/{models,licenses,VERSION}`,
  codesign du helper) ; Windows via `CMakeLists.txt` `install()`
  (`engine\upscayl-bin.exe` + models + licenses). **Windows jamais exécuté en
  vrai.**
- Version `pubspec.yaml` : `0.1.0+1`.
- Licences déposées dans le bundle (AGPL upscayl-bin, BSD modèles, NOTICE) mais
  **non exposées dans l'UI**.

## Points durs déjà identifiés

1. **`--timestamp=none` dans la build phase du helper** : la notarisation Apple
   **exige un horodatage sécurisé**. À passer en `--timestamp` (défaut) pour la
   distribution ; laisser `none` seulement en debug local.
2. **Sandbox macOS + Developer ID** : hors Mac App Store, la sandbox est
   **optionnelle**. On la garde (plus sûr, et ça marche déjà), mais il faut
   gérer l'**accès persistant au dossier de sortie** (security-scoped bookmarks)
   si on veut le mémoriser entre deux lancements. Sinon re-sélection à chaque
   session. Décision à prendre (cf. plus bas).
3. **Windows n'a jamais tourné** : l'`install()` CMake et l'exécution de
   `upscayl-bin.exe` embarqué sont à valider sur la vraie machine Windows
   (disponible). Risque réel car code jamais exercé.
4. **Mac App Store écarté** : sandbox + helper AGPL en sous-processus = review
   risquée. Distribution **directe** (site + vendeur type Paddle).

## Phases

Légende propriétaire : **[C]** = je code / configure · **[T]** = toi (compte,
achat, machine, décision) · **[C+T]** = les deux.

### Phase 0 — Prérequis logistiques (en parallèle du code) — [T]

| Item | Détail | Bloque |
|------|--------|--------|
| Compte Apple Developer | **✅ déjà en place** → certs *Developer ID Application* + *Installer* | Phase 3 mac débloquée |
| Certificat Windows | **Reporté** (décision 2026-09-10) : bêta en **`.exe` non signé**, on assume l'alerte SmartScreen le temps de faire tester. **Azure Trusted Signing** (~10 $/mois) gardé en réserve pour le lancement Windows sérieux. | Aucun bloquant bêta |
| Compte vendeur | Paddle / Lemon Squeezy (merchant of record → **gère la TVA UE**, tu es en France) vs Gumroad | Phase 5 |
| Identité produit | Nom commercial, bundle id (`dev.thiebaultmateo.proxyforge` en place), visuel d'icône | Phase 1 |

### Phase 1 — Codable maintenant, sans dépendance externe — [C]

| # | Chantier | Acceptation |
|---|----------|-------------|
| 1.1 | **Écran À-propos / Licences** (obligation AGPL) : version + build, copyright, lien source `upscayl-ncnn`, textes AGPL-3.0 / BSD-3 (modèles) / licences des deps, offre de source écrite | L'écran liste toutes les licences ; ouvrable depuis les Réglages ; contenu lu depuis les fichiers déjà embarqués |
| 1.2 | **Métadonnées de bundle** unifiées : une seule source de version (`pubspec`) propagée en `Info.plist` (mac) et version Windows ; copyright, catégorie | `flutter build` produit les bonnes chaînes de version des deux côtés |
| 1.3 | **Icône d'app** : `.icns` (mac) + `.ico` (win) depuis un master | Icône visible au dock / barre des tâches |

### Phase 2 — Packaging (artefacts non signés d'abord, validables) — [C+T]

| # | Chantier | Propriétaire | Acceptation |
|---|----------|--------------|-------------|
| 2.1 | **`.dmg` macOS** (script create-dmg) contenant le `.app` + moteur embarqué | [C] | Un `.dmg` s'ouvre, glisser-déposer vers Applications, l'app lance et **forge un deck avec upscale propre** |
| 2.2 | **Installeur Windows** — reco **Inno Setup** (distribution directe) plutôt que MSIX ; embarque `engine\` (déjà via CMake) | [C] | Un `.exe` installeur pose l'app + moteur |
| 2.3 | **Validation Windows réelle** : build + run + forge sur ta machine, image upscalée **inspectée** (leçon FT-034 : toujours regarder l'image) | [T] machine, [C] diagnostic | Deck forgé sur Windows, PDF/ZIP corrects, image nette |

### Phase 3 — Signature & notarisation — [C+T]

| # | Chantier | Propriétaire | Acceptation |
|---|----------|--------------|-------------|
| 3.1 | **macOS** : hardened runtime sur l'app, helper signé **Developer ID** avec **`--timestamp`** (corriger `=none`), notarisation `notarytool`, staple, re-signature du `.dmg` | [T] certs → [C] intégration | `spctl -a -vv` = accepté ; installe sans avertissement Gatekeeper sur une autre machine |
| 3.2 | **Windows** : signer `.exe` app + installeur — **reporté après la bêta** (Azure Trusted Signing). Bêta distribuée non signée, alerte SmartScreen assumée. | [T] plus tard → [C] intégration | Différé ; à rouvrir au lancement Windows sérieux |

### Phase 4 — Mise à jour auto (peut attendre v1.1) — [C+T]

| # | Chantier | Acceptation |
|---|----------|-------------|
| 4.1 | Auto-update via appcast (`auto_updater`/Sparkle mac + équivalent win) | L'app détecte une nouvelle version et propose l'update |
| 4.2 | Hébergement de l'appcast + binaires (R2 / GitHub Releases) — egress ~0 sur R2 | Feed servi, binaires téléchargeables |

### Phase 5 — Vente & go-live — [C+T]

| # | Chantier | Acceptation |
|---|----------|-------------|
| 5.1 | Page de vente + intégration vendeur | Achat → livraison du binaire |
| 5.2 | **Licence** : v1 **sans DRM** (vente du binaire, cohérent avec l'esprit AGPL du moteur) vs clé de licence à vérifier | Décision prise ; si clé, génération + validation offline |
| 5.3 | Bêta (toi + testeurs), checklist finale, publication | GO |

## Décisions à trancher avant/pendant

| Décision | Options | Reco |
|----------|---------|------|
| Sandbox macOS | Garder (sûr, marche déjà, + bookmarks pour mémoriser le dossier) vs retirer (plus simple) | **Garder** + bookmarks |
| Installeur Windows | Inno Setup (direct) vs MSIX (store/moderne, signature obligatoire) | **Inno Setup** |
| Certificat Windows | Non signé (bêta) vs Azure Trusted Signing (~10 $/mois) vs EV | **Non signé pour la bêta** ; Azure Trusted Signing au lancement sérieux |
| DRM licence | Sans (simple) vs clé | **Sans** en v1 |
| Auto-update | v1 vs v1.1 | **v1.1** (livrer d'abord) |

## Chemin critique (ordre conseillé)

1. **Phase 1** entièrement (moi, tout de suite) — valeur immédiate, zéro blocage.
2. **Phase 2.1 + 2.3** en parallèle — packaging mac + **validation Windows
   réelle** (le plus gros risque non levé). Windows livré **non signé** pour la
   bêta.
3. **Phase 3.1 macOS** (notarisation) — débloquée, compte Apple déjà en place.
   Phase 3.2 Windows **reportée** (Azure Trusted Signing plus tard).
4. Bêta test en distribution directe (mac notarisé, Windows non signé).
5. **Phase 5** (vente), **Phase 4** (auto-update), signature Windows ensuite.

## Hors périmètre de ce plan

Backend GPU, web app, mobile app (dépendent du service d'upscale, décision
séparée). Voir la discussion coûts : ~250–800 $/mois à 1 000 utilisateurs
actifs, financé par abonnement — à rouvrir seulement si on va vers web/mobile.
