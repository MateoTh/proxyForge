# Mini imprimante thermique BLE — notes de protocole

Support de chantier EN-002. Appareil acheté le 2026-10-06 (annonce AliExpress
1005005275957327 : « Imprimante thermique Portable MINI sans fil BT 203dpi »,
papier 57 mm), **pas encore reçu** : tout est codé à l'aveugle, d'après le
protocole de la famille « cat printer » décodé par la communauté
(projets open source Cat-Printer de NaitLee, catprinter de rbaron).

## Matériel supposé

| Grandeur | Valeur |
|----------|--------|
| Résolution | 203 dpi (8 points / mm) |
| Largeur imprimable | 384 points (48 mm) sur papier 57 mm |
| Liaison | Bluetooth Low Energy |
| Service | `0000ae30-0000-1000-8000-00805f9b34fb` |
| Écriture (sans réponse) | `0000ae01-…` |
| Notifications | `0000ae02-…` |
| Noms annoncés connus | GB01, GB02, GB03, GT01, MX05, MX06, MX08, MX09, MX10, MX11, YT01 |
| Variante **non** prise en charge | MXW01 (autre protocole : en-tête `22 21`) |

## Trame

```
51 78 <cmd> 00 <len lo> <len hi> <data…> <crc8(data)> FF
```

CRC-8 polynôme `0x07`, valeur initiale `0x00`, sans réflexion.
Vecteurs vérifiés (calcul local du 2026-10-06, identiques aux trames
publiées) :

| Données | CRC |
|---------|-----|
| `00` | `00` |
| `32` | `9E` |
| `30 00` | `F9` |
| `10` | `70` |
| `AA 55 17 38 44 5F 5F 5F 44 38 2C` | `A1` |
| `AA 55 17 00 00 00 00 00 00 00 17` | `11` |

## Commandes

| Cmd | Rôle | Données |
|-----|------|---------|
| `A1` | avance papier | n points, 2 octets LE |
| `A2` | ligne de bitmap | 48 octets, bit 0 = pixel le plus à gauche (LSB d'abord), 1 = noir |
| `A3` | état de l'appareil | `00` |
| `A4` | qualité / dpi | `32` (200 dpi) |
| `A6` | treillis début / fin | 11 octets (voir CRC) |
| `A9` | appliquer | `00` |
| `AE` | contrôle de flux (notification) | `10` pause, `00` reprise |
| `AF` | énergie (noirceur) | 2 octets LE |
| `BD` | vitesse | 1 octet (32 image, 8 avance) |
| `BE` | mode | `01` |

## Séquence d'une impression

`A3 00` · `A4 32` · `BD 20` · `AF <énergie>` · `BE 01` · `A9 00` ·
`A6 début` · `A2 ×hauteur` · `A6 fin` · `BD 08` · `A1 <avance>` · `A3 00`

## À vérifier à réception (risques connus)

1. Nom BLE annoncé → famille (si MXW01 ou autre : nouvel adaptateur).
2. Ordre des bits (LSB d'abord supposé).
3. Énergie : léger 8000 / normal 12000 / foncé 16000 (supposé).
4. Cadence d'envoi : délai entre paquets, respect de la pause `AE 10`.
5. Avance finale suffisante pour déchirer sous la barre.
6. Connexion : `connectToAdvertisingDevice` (scan préalable 5 s, service
   `ae30`) — vérifier que l'imprimante annonce bien ce service ; sinon,
   passer au scan sans filtre.
7. Reprise après échec : on réimprime le ticket dont les lignes partaient ;
   la mémoire tampon de l'imprimante peut faire qu'il était déjà sorti.

## Format du ticket (EN-003)

384 × 536 points = 48 × 67 mm. Série : 24 points (3 mm) et un pointillé
entre deux tickets, une seule préparation et une seule avance finale
(80 points). Pas d'une série ≈ 70 mm : rouleau 57 × 30 (≈ 10 m) ≈ 140
jetons, 57 × 25 (≈ 6 m) ≈ 85 — estimations, longueur de rouleau non
garantie par l'annonce.

## Appareil reçu (2026-10-22, OnePlus 9 / Android 14)

- Nom annoncé **`PD01`**, adresse `D1:08:30:21:EA:A2`, RSSI ≈ −70 dBm.
- **L'annonce** porte le service **`af30`** (pas `ae30`) : l'app le classait
  « Autres appareils ». Corrigé : `PD01` et `af30` reconnus (`PrinterFamily`).
- **La table GATT**, elle, expose `ae30` (`ae01` écriture sans réponse,
  `ae02` notifications, `ae03` / `ae04`, `ae05`, `ae10`) et `ae3a`
  (`ae3b` / `ae3c`) — pas de `af30`. L'adaptateur prend désormais les
  caractéristiques dans la table réelle (`ae30` puis `af30`, sinon la
  première inscriptible / notifiable du service).
- Connexion établie, MTU négocié **248** (paquets de 245 octets).
- Reste à juger sur ticket : noirceur, ordre des bits, cadence, avance.
