#!/usr/bin/env python3
"""
proxyforge — decklist .txt  ->  ZIP d'images upscalées, prêt à importer dans Proxxied.

Pipeline :
  1. parse la decklist (`1 Nom (EXT) numero`)
  2. resout chaque carte via l'API Scryfall (endpoint /cards/collection, 75 par requete)
  3. telecharge les PNG (745x1040, ~300 dpi) avec cache disque permanent
  4. upscale chaque carte UNIQUE une seule fois via upscayl-bin (GPU Metal/MoltenVK)
  5. duplique selon les quantites et zippe le tout

Usage :
    python3 proxyforge.py deck.txt
    python3 proxyforge.py deck.txt --scale 2 --model upscayl-standard-4x
    python3 proxyforge.py deck.txt --no-upscale          # test rapide sans GPU

Dependances : requests  (pip install requests)
"""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import time
import zipfile
from dataclasses import dataclass, field
from pathlib import Path

import requests

# --------------------------------------------------------------------------
# Configuration
# --------------------------------------------------------------------------

SCRYFALL_API = "https://api.scryfall.com"
# Scryfall demande un User-Agent explicite et ~100ms entre les requetes.
HEADERS = {
    "User-Agent": "proxyforge/1.0 (usage perso, impression proxy)",
    "Accept": "application/json",
}
RATE_LIMIT_S = 0.12
CHUNK = 75  # limite de l'endpoint /cards/collection

CACHE_DIR = Path.home() / ".cache" / "proxyforge"

# Emplacement du binaire embarque dans Upscayl.app sur macOS.
# A verifier chez toi :  find /Applications/Upscayl.app -name 'upscayl-bin'
UPSCAYL_APP = Path("/Applications/Upscayl.app/Contents/Resources")
DEFAULT_MODEL = "upscayl-standard-4x"

# Caracteres interdits dans un nom de fichier
SANITIZE = re.compile(r'[<>:"/\\|?*\x00-\x1f]')

# `1 Adrix et Nev, jumemages (C21) 336`  /  `4x Lightning Bolt (2ED) 162`
# Les numeros de collection peuvent contenir des lettres et des symboles (★, †, a/b).
LINE_RE = re.compile(
    r"^\s*(?P<qty>\d+)\s*x?\s+"
    r"(?P<name>.+?)\s+"
    r"\((?P<set>[\w]{2,6})\)\s+"
    r"(?P<num>[\w\u2605\u2020\-]+)\s*$",
    re.UNICODE,
)
# Fallback : `1 Nom` sans extension ni numero
LINE_RE_SIMPLE = re.compile(r"^\s*(?P<qty>\d+)\s*x?\s+(?P<name>.+?)\s*$")


@dataclass
class Entry:
    """Une ligne de decklist."""

    qty: int
    name: str
    set_code: str | None = None
    number: str | None = None
    # Rempli apres resolution Scryfall. Une entree par face imprimable.
    faces: list[tuple[str, str]] = field(default_factory=list)  # (suffixe, url)

    @property
    def key(self) -> str:
        if self.set_code and self.number:
            return f"{self.set_code}-{self.number}"
        return f"name-{slug(self.name)}"


def slug(text: str) -> str:
    return SANITIZE.sub("", text).strip().replace("  ", " ")


# --------------------------------------------------------------------------
# 1. Parsing
# --------------------------------------------------------------------------


def parse_decklist(path: Path) -> list[Entry]:
    entries: list[Entry] = []
    skipped: list[str] = []

    for raw in path.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        # Ignore vides, commentaires, et en-tetes de section type "Deck" / "Sideboard"
        if not line or line.startswith(("#", "//")):
            continue

        m = LINE_RE.match(line)
        if m:
            entries.append(
                Entry(
                    qty=int(m.group("qty")),
                    name=m.group("name").strip(),
                    set_code=m.group("set").lower(),
                    number=m.group("num"),
                )
            )
            continue

        m = LINE_RE_SIMPLE.match(line)
        if m:
            entries.append(Entry(qty=int(m.group("qty")), name=m.group("name").strip()))
            continue

        skipped.append(line)

    if skipped:
        print(f"  ! {len(skipped)} ligne(s) non reconnue(s) :", file=sys.stderr)
        for s in skipped[:5]:
            print(f"      {s}", file=sys.stderr)

    return entries


# --------------------------------------------------------------------------
# 2. Resolution Scryfall
# --------------------------------------------------------------------------


def extract_faces(card: dict) -> list[tuple[str, str]]:
    """Renvoie [(suffixe, url_png)]. Une seule face pour une carte normale,
    deux pour une DFC (transform, modal_dfc, meld...)."""
    layout = card.get("layout", "")
    faces = card.get("card_faces")

    # Les splits / adventures / flip ont card_faces mais UNE seule image physique.
    two_sided = layout in {"transform", "modal_dfc", "double_faced_token", "reversible_card"}

    if faces and two_sided:
        out = []
        for i, face in enumerate(faces):
            uris = face.get("image_uris") or {}
            url = uris.get("png") or uris.get("large")
            if url:
                out.append(("" if i == 0 else " (back)", url))
        if out:
            return out

    uris = card.get("image_uris") or {}
    url = uris.get("png") or uris.get("large")
    return [("", url)] if url else []


def resolve(entries: list[Entry]) -> None:
    """Remplit entry.faces via /cards/collection, par lots de 75."""
    # On ne resout qu'une fois chaque carte unique.
    by_key: dict[str, list[Entry]] = {}
    for e in entries:
        by_key.setdefault(e.key, []).append(e)

    uniques = [v[0] for v in by_key.values()]
    print(f"  {len(uniques)} carte(s) unique(s) a resoudre")

    for i in range(0, len(uniques), CHUNK):
        batch = uniques[i : i + CHUNK]
        identifiers = []
        for e in batch:
            if e.set_code and e.number:
                identifiers.append({"set": e.set_code, "collector_number": e.number})
            else:
                identifiers.append({"name": e.name})

        r = requests.post(
            f"{SCRYFALL_API}/cards/collection",
            headers=HEADERS,
            json={"identifiers": identifiers},
            timeout=30,
        )
        r.raise_for_status()
        payload = r.json()

        # Scryfall renvoie `data` dans l'ordre demande, et `not_found` a part.
        for e, card in zip(batch, payload.get("data", [])):
            e.faces = extract_faces(card)
            for clone in by_key[e.key]:
                clone.faces = e.faces
                clone.name = card.get("name", clone.name)

        for nf in payload.get("not_found", []):
            print(f"  ! introuvable sur Scryfall : {nf}", file=sys.stderr)

        time.sleep(RATE_LIMIT_S)


# --------------------------------------------------------------------------
# 3. Telechargement (avec cache permanent)
# --------------------------------------------------------------------------


def download(entries: list[Entry], raw_dir: Path) -> dict[str, Path]:
    """Telecharge les faces uniques. Renvoie {nom_de_base: chemin_dans_raw_dir}."""
    cache = CACHE_DIR / "scryfall"
    cache.mkdir(parents=True, exist_ok=True)
    raw_dir.mkdir(parents=True, exist_ok=True)

    result: dict[str, Path] = {}
    hits = 0

    for e in entries:
        for suffix, url in e.faces:
            base = f"{slug(e.name)}{suffix}"
            if base in result:
                continue

            cached = cache / f"{e.key}{suffix.strip() or ''}.png".replace(" ", "_")
            if cached.exists():
                hits += 1
            else:
                r = requests.get(url, headers=HEADERS, timeout=60)
                r.raise_for_status()
                cached.write_bytes(r.content)
                time.sleep(RATE_LIMIT_S)

            dest = raw_dir / f"{base}.png"
            shutil.copyfile(cached, dest)
            result[base] = dest

    print(f"  {len(result)} image(s) ({hits} depuis le cache)")
    return result


# --------------------------------------------------------------------------
# 4. Upscale
# --------------------------------------------------------------------------


def find_upscayl() -> tuple[Path, Path] | None:
    """Localise upscayl-bin et son dossier models."""
    candidates = [
        UPSCAYL_APP / "bin" / "upscayl-bin",
        UPSCAYL_APP / "app.asar.unpacked" / "resources" / "mac" / "bin" / "upscayl-bin",
    ]
    for bin_path in candidates:
        if bin_path.exists():
            models = bin_path.parent.parent / "models"
            if models.exists():
                return bin_path, models

    # Sinon, dans le PATH (upscayl-bin ou realesrgan-ncnn-vulkan)
    for name in ("upscayl-bin", "realesrgan-ncnn-vulkan"):
        found = shutil.which(name)
        if found:
            p = Path(found)
            return p, p.parent / "models"
    return None


def upscale(raw_dir: Path, up_dir: Path, scale: int, model: str) -> bool:
    tools = find_upscayl()
    if not tools:
        print(
            "  ! upscayl-bin introuvable. Lance :\n"
            "      find /Applications/Upscayl.app -name 'upscayl-bin'\n"
            "    puis ajuste UPSCAYL_APP en haut du script.",
            file=sys.stderr,
        )
        return False

    bin_path, models_dir = tools
    up_dir.mkdir(parents=True, exist_ok=True)

    # upscayl-bin accepte un dossier en entree/sortie -> traitement par lot en un appel.
    cmd = [
        str(bin_path),
        "-i", str(raw_dir),
        "-o", str(up_dir),
        "-s", str(scale),
        "-n", model,
        "-m", str(models_dir),
        "-f", "png",
    ]
    print(f"  {' '.join(cmd[:1])} … modele={model} x{scale}")
    proc = subprocess.run(cmd, capture_output=True, text=True)
    if proc.returncode != 0:
        print(f"  ! upscayl a echoue :\n{proc.stderr[-800:]}", file=sys.stderr)
        return False
    return True


# --------------------------------------------------------------------------
# 5. Duplication selon quantites + ZIP
# --------------------------------------------------------------------------


def build_zip(entries: list[Entry], src_dir: Path, out_zip: Path) -> int:
    """Emet un fichier par exemplaire physique. Un 4x Lightning Bolt donne
    4 fichiers issus d'un seul upscale, ce qui garantit que la grille se
    remplit quelle que soit la facon dont Proxxied compte les quantites."""
    count = 0
    with zipfile.ZipFile(out_zip, "w", zipfile.ZIP_DEFLATED, compresslevel=1) as zf:
        for e in entries:
            for suffix, _ in e.faces:
                base = f"{slug(e.name)}{suffix}"
                src = src_dir / f"{base}.png"
                if not src.exists():
                    print(f"  ! manquant : {src.name}", file=sys.stderr)
                    continue
                for copy_idx in range(1, e.qty + 1):
                    tag = "" if e.qty == 1 else f" [{copy_idx}]"
                    # Le suffixe " (back)" reste EN FIN de nom : c'est la
                    # convention la plus courante pour l'appariement recto/verso.
                    if suffix:
                        arcname = f"{slug(e.name)}{tag}{suffix}.png"
                    else:
                        arcname = f"{slug(e.name)}{tag}.png"
                    zf.write(src, arcname)
                    count += 1
    return count


# --------------------------------------------------------------------------


def main() -> int:
    ap = argparse.ArgumentParser(description="Decklist -> ZIP upscale pour Proxxied")
    ap.add_argument("decklist", type=Path)
    ap.add_argument("--out", type=Path, default=Path("./proxyforge-out"))
    ap.add_argument("--scale", type=int, default=2, choices=[2, 3, 4])
    ap.add_argument("--model", default=DEFAULT_MODEL)
    ap.add_argument("--no-upscale", action="store_true",
                    help="saute l'upscale (test rapide, images Scryfall brutes)")
    ap.add_argument("--keep", action="store_true", help="conserve les dossiers intermediaires")
    args = ap.parse_args()

    if not args.decklist.exists():
        print(f"Fichier introuvable : {args.decklist}", file=sys.stderr)
        return 1

    work = args.out
    raw_dir, up_dir = work / "raw", work / "upscaled"
    work.mkdir(parents=True, exist_ok=True)

    print("[1/5] Parsing de la decklist")
    entries = parse_decklist(args.decklist)
    if not entries:
        print("Aucune carte reconnue.", file=sys.stderr)
        return 1
    total = sum(e.qty for e in entries)
    print(f"  {len(entries)} ligne(s), {total} carte(s) au total")

    print("[2/5] Resolution Scryfall")
    resolve(entries)
    entries = [e for e in entries if e.faces]
    if not entries:
        print("Aucune image resolue.", file=sys.stderr)
        return 1

    print("[3/5] Telechargement")
    download(entries, raw_dir)

    src = raw_dir
    if args.no_upscale:
        print("[4/5] Upscale — saute (--no-upscale)")
    else:
        print("[4/5] Upscale")
        if upscale(raw_dir, up_dir, args.scale, args.model):
            src = up_dir
        else:
            print("  -> on continue avec les images brutes", file=sys.stderr)

    print("[5/5] Construction du ZIP")
    out_zip = work / f"{args.decklist.stem}.zip"
    n = build_zip(entries, src, out_zip)

    if not args.keep:
        shutil.rmtree(raw_dir, ignore_errors=True)
        if src == up_dir:
            shutil.rmtree(up_dir, ignore_errors=True)

    size_mb = out_zip.stat().st_size / 1e6
    print(f"\nOK : {out_zip}  ({n} fichiers, {size_mb:.1f} Mo)")
    print("   -> a importer dans Proxxied via Upload Library")
    return 0


if __name__ == "__main__":
    sys.exit(main())
