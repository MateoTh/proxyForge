#!/usr/bin/env python3
"""Génère assets/token_names_fr.json (FT-075) : sous-types de jetons
français → anglais, depuis Scryfall (seul service autorisé).

Scryfall n'a aucune impression française de jeton, mais les cartes
françaises traduisent leurs sous-types dans la ligne de type imprimée, dans
le même ordre que l'anglais, reliés par « et » :
« Creature — Human Warrior » ↔ « Créature : humain et guerrier ».
On aligne donc mot à mot. Aucune traduction n'est écrite à la main : un
sous-type sans impression française reste cherchable en anglais.

Usage : python3 tool/gen_token_names_fr.py   (≈ 3 min, ~250 requêtes)
"""
import datetime
import json
import os
import re
import sys
import time
import unicodedata
import urllib.error
import urllib.parse
import urllib.request

HEADERS = {
    'User-Agent': 'proxyforge/0.1 (usage perso, impression proxy)',
    'Accept': 'application/json',
}
API = 'https://api.scryfall.com/cards/search'
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'token_names_fr.json')


def get(url, attempts=4):
    """Une requête, espacée de 600 ms (outil hors ligne : on ménage
    Scryfall) ; sur 429, attend 65 s et réessaie."""
    for _ in range(attempts):
        time.sleep(0.6)
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers=HEADERS)) as r:
                return json.loads(r.read())
        except urllib.error.HTTPError as e:
            body = json.loads(e.read())
            if e.code != 429:
                return body
            print('rate limited, pause 65 s', file=sys.stderr)
            time.sleep(65)
    sys.exit('Scryfall refuse encore après plusieurs pauses : abandon.')


def search(q, **params):
    return get(API + '?' + urllib.parse.urlencode({'q': q, **params}))


def normalize(text):
    """Minuscules, sans accents : la clé de recherche côté app."""
    text = unicodedata.normalize('NFKD', text.lower())
    return ''.join(c for c in text if not unicodedata.combining(c)).strip()


def token_subtypes():
    subs = set()
    url = API + '?' + urllib.parse.urlencode({'q': 't:token'})
    while url:
        page = get(url)
        for card in page.get('data', []):
            for face in card.get('card_faces') or [card]:
                line = face.get('type_line', '')
                if '—' in line:
                    subs.update(line.split('—', 1)[1].split())
        url = page.get('next_page') if page.get('has_more') else None
    return sorted(subs)


def french_subtypes(printed):
    parts = re.split(r'\s[—:]\s|\s?:\s', printed, maxsplit=1)
    if len(parts) < 2:
        return None
    return [p.strip().lower() for p in re.split(r'\s+et\s+|,\s*', parts[1]) if p.strip()]


def translate(sub):
    page = search(f't:"{sub}" lang:fr', unique='prints')
    for card in page.get('data', []):
        for face in card.get('card_faces') or [card]:
            line = face.get('type_line', '')
            printed = face.get('printed_type_line') or card.get('printed_type_line')
            if not printed or '—' not in line:
                continue
            english = line.split('—', 1)[1].split()
            french = french_subtypes(printed)
            if french and len(french) == len(english) and sub in english:
                return french[english.index(sub)]
    return None


def main():
    subs = token_subtypes()
    terms, missing = {}, []
    for sub in subs:
        fr = translate(sub)
        if fr is None:
            missing.append(sub)
            continue
        key = normalize(fr)
        if key != normalize(sub):  # « zombie » → « zombie » : inutile
            terms.setdefault(key, sub.lower())
        print(f'{sub} -> {fr}', file=sys.stderr)
    out = {
        'generated': datetime.date.today().isoformat(),
        'source': 'Scryfall, lignes de type imprimées des cartes françaises',
        'terms': dict(sorted(terms.items())),
        'untranslated': missing,
    }
    with open(OUT, 'w', encoding='utf-8') as f:
        json.dump(out, f, ensure_ascii=False, indent=1)
        f.write('\n')
    print(f'{len(terms)} termes, {len(missing)} sans traduction -> {OUT}', file=sys.stderr)


if __name__ == '__main__':
    main()
