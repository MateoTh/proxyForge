// gen_icon.swift — génère l'icône d'application proxyforge (FT-042) en PNG,
// sans dépendance (CoreGraphics / ImageIO). Squircle violet + carte blanche +
// grille 3×3 violette sans la cellule centrale (repère 64×64 du logo).
//
// Usage : swift tool/gen_icon.swift <sortie.png> [taille]   (taille par défaut 1024)
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let outPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "app_icon_1024.png"
let S = CommandLine.arguments.count > 2 ? Double(CommandLine.arguments[2]) ?? 1024 : 1024

let violet = CGColor(srgbRed: 124/255, green: 92/255, blue: 240/255, alpha: 1)
let white = CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1)

let cs = CGColorSpace(name: CGColorSpace.sRGB)!
guard let ctx = CGContext(
  data: nil, width: Int(S), height: Int(S), bitsPerComponent: 8, bytesPerRow: 0,
  space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else { fatalError("contexte") }

// Origine en haut à gauche (y vers le bas).
ctx.translateBy(x: 0, y: S)
ctx.scaleBy(x: 1, y: -1)
ctx.setAllowsAntialiasing(true)

func rrect(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double, _ color: CGColor) {
  let path = CGPath(
    roundedRect: CGRect(x: x, y: y, width: w, height: h),
    cornerWidth: r, cornerHeight: r, transform: nil)
  ctx.addPath(path); ctx.setFillColor(color); ctx.fillPath()
}

// Tuile squircle pleine, rayon 22,5 % du côté.
rrect(0, 0, S, S, 0.225 * S, violet)

// Logo (repère 64×64), carte ≈ 57 % du côté, centré.
let k = 0.70 * S / 64.0
let off = 0.15 * S
func mrect(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double, _ c: CGColor) {
  rrect(off + x * k, off + y * k, w * k, h * k, r * k, c)
}
mrect(6, 5, 52, 54, 10, white)
let cells: [(Double, Double)] = [
  (14, 12.5), (27.5, 12.5), (41, 12.5),
  (14, 26), (41, 26),
  (14, 39.5), (27.5, 39.5), (41, 39.5),
]
for (cx, cy) in cells { mrect(cx, cy, 9, 12, 1, violet) }

guard let img = ctx.makeImage() else { fatalError("image") }
let url = URL(fileURLWithPath: outPath) as CFURL
guard let dst = CGImageDestinationCreateWithURL(url, UTType.png.identifier as CFString, 1, nil)
else { fatalError("destination") }
CGImageDestinationAddImage(dst, img, nil)
if !CGImageDestinationFinalize(dst) { fatalError("écriture") }
print("écrit \(outPath) (\(Int(S))px)")
