# proxyforge — pointeur agents

Lire d'abord :

1. [AGENTS.md](AGENTS.md) — STOP conditions + stack
2. [RUNBOOK-US.md](RUNBOOK-US.md) — pipeline SDD
3. [.cursor/rules/design-freeze.mdc](.cursor/rules/design-freeze.mdc) — pas d'écran sans maquette

Application desktop Flutter + Bloc, feature-first, macOS + Windows.
Spécification de référence : `refs/proxyforge/proxyforge.py` (le lire avant
toute décision de pipeline). Brief : `refs/proxyforge/PORTAGE.md`.

Décisions figées (ne pas rouvrir) : réécriture Dart complète, pas de sidecar
Python ; **moteur d'upscale `realesrgan-ncnn-vulkan` embarqué** (MIT, FT-031)
et **seule source** — la détection d'Upscayl est supprimée (FT-032) ; pas de
Chromium embarqué.
