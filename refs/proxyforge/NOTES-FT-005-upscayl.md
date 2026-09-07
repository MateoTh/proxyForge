# Notes de cadrage FT-005 — détection / lancement Upscayl

Faits relevés le 2026-09-07 sur la machine de dev (macOS), à transformer en
variantes de domaine et fixtures au P2 de FT-005.

## Installation réelle

- Binaire : `/Applications/Upscayl.app/Contents/Resources/bin/upscayl-bin`
  (premier candidat du script Python ; pas de variante `app.asar.unpacked`).
- Modèles : `/Applications/Upscayl.app/Contents/Resources/models`, **7**
  `.param` : `digital-art-4x`, `high-fidelity-4x`, `remacri-4x`,
  `ultramix-balanced-4x`, `ultrasharp-4x`, `upscayl-lite-4x`,
  `upscayl-standard-4x`. Rien dans le `PATH`.
- Le harnais FT-002 suppose `[upscayl-lite-4x, upscayl-standard-4x]` : la
  liste réelle doit remplacer cette hypothèse dans les fixtures.

## À arbitrer

1. **« Choisir manuellement… » accepte un `.app`.** Le sélecteur macOS traite
   un paquet comme un fichier : impossible de descendre dans
   `Contents/Resources/bin` sans `⌘⇧G`. `upscaylOverride` peut donc désigner
   soit un binaire, soit un bundle `.app` → le locator résout le binaire
   dedans avec les mêmes candidats que la détection automatique.
2. **Sandbox macOS.** L'app est sandboxée (`app-sandbox`). Lancer un binaire
   situé dans un autre bundle (`Process.run`) et lire/écrire les dossiers
   `raw/` / `upscaled/` : vérifier ce que le sandbox autorise (le binaire
   hérite du sandbox ; accès GPU Metal/Vulkan à confirmer). Alternatives si
   bloqué : désactiver le sandbox (usage perso, pas de Mac App Store) —
   décision produit à consigner.
3. **Réseau** : `com.apple.security.network.client` à ajouter avec FT-003
   (Scryfall), même famille d'entitlement que le `[FIX]` `files.user-selected`.
