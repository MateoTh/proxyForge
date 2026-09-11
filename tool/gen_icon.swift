// gen_icon.swift — génère l'icône d'application proxyforge (FT-042, étendu
// aux cibles mobiles par FT-051) en PNG, sans dépendance (CoreGraphics /
// ImageIO). Logo figé : carte blanche arrondie + grille 3×3 violette **sans
// la cellule centrale** (repère 64×64 de refs/identity/proxyforge-mark.svg).
//
// Usage : swift tool/gen_icon.swift <sortie.png> [taille] [mode]
//
//   squircle (défaut) — tuile violette arrondie à 22,5 %, logo à 70 %.
//                       macOS, qui n'arrondit pas lui-même.
//   square            — tuile violette **carrée pleine**, logo à 70 %, sans
//                       canal alpha. iOS et le lanceur Android appliquent
//                       leur propre masque ; une icône déjà arrondie ou
//                       transparente s'y rend mal (et l'App Store refuse
//                       l'alpha).
//   logo              — logo seul sur fond transparent, à 55 % (zone sûre de
//                       l'icône adaptative Android, 108 dp dont ~66 visibles
//                       en toutes circonstances). Les cellules sont
//                       **évidées** : posé sur le fond violet de la couche
//                       `background`, le rendu est identique aux autres. Sert
//                       aussi de couche `monochrome` (Android 13+), que le
//                       système reteinte à partir des pixels opaques.
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let outPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "app_icon_1024.png"
let S = CommandLine.arguments.count > 2 ? Double(CommandLine.arguments[2]) ?? 1024 : 1024
let mode = CommandLine.arguments.count > 3 ? CommandLine.arguments[3] : "squircle"

guard ["squircle", "square", "logo"].contains(mode) else {
  fatalError("mode inconnu : \(mode) (squircle | square | logo)")
}

let transparent = mode == "logo"
let logoScale = transparent ? 0.55 : 0.70
let tileRadius = mode == "squircle" ? 0.225 : 0.0

let violet = CGColor(srgbRed: 124/255, green: 92/255, blue: 240/255, alpha: 1)
let white = CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1)

let cs = CGColorSpace(name: CGColorSpace.sRGB)!
// Sans transparence on écrit du RVB pur (pas de canal alpha dans le PNG).
let bitmapInfo = transparent
  ? CGImageAlphaInfo.premultipliedLast.rawValue
  : CGImageAlphaInfo.noneSkipLast.rawValue
guard let ctx = CGContext(
  data: nil, width: Int(S), height: Int(S), bitsPerComponent: 8, bytesPerRow: 0,
  space: cs, bitmapInfo: bitmapInfo
) else { fatalError("contexte") }

// Origine en haut à gauche (y vers le bas).
ctx.translateBy(x: 0, y: S)
ctx.scaleBy(x: 1, y: -1)
ctx.setAllowsAntialiasing(true)

func rrect(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double, _ color: CGColor?) {
  let path = CGPath(
    roundedRect: CGRect(x: x, y: y, width: w, height: h),
    cornerWidth: r, cornerHeight: r, transform: nil)
  ctx.addPath(path)
  if let color {
    ctx.setBlendMode(.normal)
    ctx.setFillColor(color)
  } else {
    // Cellule évidée : on perce la carte pour laisser voir la couche du
    // dessous (fond violet de l'icône adaptative).
    ctx.setBlendMode(.clear)
    ctx.setFillColor(white)
  }
  ctx.fillPath()
  ctx.setBlendMode(.normal)
}

if !transparent {
  rrect(0, 0, S, S, tileRadius * S, violet)
}

// Logo (repère 64×64), centré, à `logoScale` du côté.
let k = logoScale * S / 64.0
let off = (1 - logoScale) / 2 * S
func mrect(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double, _ c: CGColor?) {
  rrect(off + x * k, off + y * k, w * k, h * k, r * k, c)
}
mrect(6, 5, 52, 54, 10, white)
let cells: [(Double, Double)] = [
  (14, 12.5), (27.5, 12.5), (41, 12.5),
  (14, 26), (41, 26),
  (14, 39.5), (27.5, 39.5), (41, 39.5),
]
for (cx, cy) in cells { mrect(cx, cy, 9, 12, 1, transparent ? nil : violet) }

guard let img = ctx.makeImage() else { fatalError("image") }
let url = URL(fileURLWithPath: outPath) as CFURL
guard let dst = CGImageDestinationCreateWithURL(url, UTType.png.identifier as CFString, 1, nil)
else { fatalError("destination") }
CGImageDestinationAddImage(dst, img, nil)
if !CGImageDestinationFinalize(dst) { fatalError("écriture") }
print("écrit \(outPath) (\(Int(S))px, \(mode))")
