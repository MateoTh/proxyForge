// gen_icon.swift — génère les icônes d'application proxyforge (FT-093, après
// FT-042 et FT-051) en PNG, et assemble l'icône Windows (.ico). Sans
// dépendance : CoreGraphics / ImageIO.
//
// Marque Forge figée (refs/theme-forge/logo/geometrie-logo.txt) : repère
// 64 × 64, 3 × 3 carrés de 16 aux positions 4 / 24 / 44, aucun arrondi.
// Huit carrés papier de planche #F2EDE4, celui du centre orange #FF8C1A, sur
// une tuile d'encre #0E0D0B.
//
// Usage :
//   swift tool/gen_icon.swift <sortie.png> <taille> <mode>
//   swift tool/gen_icon.swift --ico <sortie.ico> <png> [<png> …]
//
// Modes :
//   macos       tuile arrondie (22,5 %) de 824/1024 décalée de 100/1024 dans
//               un canevas transparent (grille d'Apple), marque à 70 % de la
//               tuile ; 16 et 32 : tables calées au pixel.
//   windows     carré plein à bord vif, sans alpha ; tailles 16, 24, 32, 48
//               et 256 seulement, chacune avec sa table. Sert aussi au
//               favicon (32).
//   square      carré plein sans alpha, marque à 70 % : iOS (l'App Store
//               refuse l'alpha), lanceur Android classique, PWA « any ».
//   maskable    carré plein sans alpha, marque à 52 % (zone sûre de 80 %).
//   foreground  couche premier plan de l'icône adaptative Android (108 dp) :
//               transparente, marque de 44/108 décalée de 32/108.
//   monochrome  même géométrie, huit carrés blancs opaques et centre évidé :
//               le système reteinte la couche (Android 13+).
//
// Calage : en dessous de 256 px, hors tables, les carrés tombent sur des
// pixels entiers (règle de FT-093) :
//   cellule = round(S·f/4), gouttière = max(1, round(S·f/16)),
//   marque = 3·cellule + 2·gouttière, décalage = round((S − marque)/2).
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// MARK: - Assemblage .ico

/// ICO à entrées PNG (Windows Vista et plus) : en-tête de 6 octets, une
/// entrée de 16 octets par image (largeur et hauteur sur un octet, 0 = 256),
/// puis les PNG bout à bout. Little-endian.
func packIco(_ out: String, _ pngs: [String]) {
  var images: [(Int, Data)] = []
  for path in pngs {
    guard let data = FileManager.default.contents(atPath: path) else {
      fatalError("lecture impossible : \(path)")
    }
    let width = data[16..<20].reduce(0) { $0 << 8 | Int($1) }
    images.append((width, data))
  }
  images.sort { $0.0 < $1.0 }

  var ico = Data()
  func u16(_ v: Int) { ico.append(contentsOf: [UInt8(v & 0xFF), UInt8(v >> 8 & 0xFF)]) }
  func u32(_ v: Int) {
    ico.append(contentsOf: (0..<4).map { UInt8(v >> (8 * $0) & 0xFF) })
  }
  u16(0)
  u16(1)
  u16(images.count)
  var offset = 6 + 16 * images.count
  for (width, data) in images {
    let side = UInt8(width >= 256 ? 0 : width)
    ico.append(contentsOf: [side, side, 0, 0])
    u16(1)  // plans
    u16(32)  // bits par pixel
    u32(data.count)
    u32(offset)
    offset += data.count
  }
  for (_, data) in images { ico.append(data) }
  guard FileManager.default.createFile(atPath: out, contents: ico) else {
    fatalError("écriture impossible : \(out)")
  }
  print("écrit \(out) (\(images.map { $0.0 }))")
}

let args = CommandLine.arguments
if args.count > 1 && args[1] == "--ico" {
  guard args.count > 3 else { fatalError("usage : --ico <sortie.ico> <png>…") }
  packIco(args[2], Array(args[3...]))
  exit(0)
}

// MARK: - Rendu d'une icône

guard args.count == 4, let size = Int(args[2]), size > 0 else {
  fatalError("usage : gen_icon.swift <sortie.png> <taille> <mode>")
}
let outPath = args[1]
let mode = args[3]
let S = Double(size)

let modes = ["macos", "windows", "square", "maskable", "foreground", "monochrome"]
guard modes.contains(mode) else {
  fatalError("mode inconnu : \(mode) (\(modes.joined(separator: " | ")))")
}

func rgb(_ hex: UInt32) -> CGColor {
  CGColor(
    srgbRed: Double(hex >> 16 & 0xFF) / 255,
    green: Double(hex >> 8 & 0xFF) / 255,
    blue: Double(hex & 0xFF) / 255,
    alpha: 1)
}
let ink = rgb(0x0E0D0B)
let paper = rgb(0xF2EDE4)
let orange = rgb(0xFF8C1A)
let white = rgb(0xFFFFFF)

/// Placement de la marque : soit en pixels entiers (côté d'un carré et trois
/// positions, identiques en x et en y), soit en flottant (origine et échelle
/// du repère 64).
enum Mark {
  case snapped(cell: Double, positions: [Double])
  case exact(origin: Double, scale: Double)

  var cells: [CGRect] {
    switch self {
    case let .snapped(cell, p):
      return p.flatMap { y in p.map { x in CGRect(x: x, y: y, width: cell, height: cell) } }
    case let .exact(o, k):
      let p: [Double] = [4, 24, 44]
      return p.flatMap { y in
        p.map { x in CGRect(x: o + x * k, y: o + y * k, width: 16 * k, height: 16 * k) }
      }
    }
  }
}

/// Règle de calage de FT-093, pour une marque d'échelle `f` dans `side` px.
func snap(_ side: Double, _ f: Double) -> Mark {
  let cell = (side * f / 4).rounded()
  let gutter = max(1, (side * f / 16).rounded())
  let mark = 3 * cell + 2 * gutter
  let off = ((side - mark) / 2).rounded()
  return .snapped(cell: cell, positions: [off, off + cell + gutter, off + 2 * (cell + gutter)])
}

/// Marque centrée, d'échelle `f`, dans un carré plein de côté `S`.
func filled(_ f: Double) -> Mark {
  if S <= 256 { return snap(S, f) }
  let mark = f * S
  return .exact(origin: (S - mark) / 2, scale: mark / 64)
}

var tile: (rect: CGRect, radius: Double)?
var mark: Mark
var transparent = false
var cellColor = paper
var centreColor: CGColor? = orange

switch mode {
case "macos":
  transparent = true
  switch size {
  case 16:
    tile = (CGRect(x: 0, y: 0, width: 16, height: 16), 3)
    mark = .snapped(cell: 4, positions: [1, 6, 11])
  case 32:
    tile = (CGRect(x: 2, y: 2, width: 28, height: 28), 6.3)
    mark = .snapped(cell: 6, positions: [5, 13, 21])
  default:
    let x = 100.0 / 1024 * S
    let w = 824.0 / 1024 * S
    tile = (CGRect(x: x, y: x, width: w, height: w), 0.225 * w)
    let m = 0.70 * w
    mark = .exact(origin: x + (w - m) / 2, scale: m / 64)
  }
case "windows":
  tile = (CGRect(x: 0, y: 0, width: S, height: S), 0)
  let tables: [Int: (Double, [Double])] = [
    16: (4, [1, 6, 11]),
    24: (6, [2, 9, 16]),
    32: (6, [5, 13, 21]),
    48: (10, [6, 19, 32]),
    256: (56, [30, 100, 170]),
  ]
  guard let t = tables[size] else {
    fatalError("windows : tailles 16, 24, 32, 48 ou 256 seulement")
  }
  mark = .snapped(cell: t.0, positions: t.1)
case "square":
  tile = (CGRect(x: 0, y: 0, width: S, height: S), 0)
  mark = filled(0.70)
case "maskable":
  tile = (CGRect(x: 0, y: 0, width: S, height: S), 0)
  mark = filled(0.52)
default:  // foreground, monochrome : couche de 108 dp
  transparent = true
  let f = 44.0 / 108
  if S <= 256 {
    mark = snap(S, f)
  } else {
    mark = .exact(origin: 32.0 / 108 * S, scale: f * S / 64)
  }
  if mode == "monochrome" {
    cellColor = white
    centreColor = nil
  }
}

let cs = CGColorSpace(name: CGColorSpace.sRGB)!
// Sans transparence on écrit du RVB pur : pas de canal alpha dans le PNG.
let bitmapInfo = transparent
  ? CGImageAlphaInfo.premultipliedLast.rawValue
  : CGImageAlphaInfo.noneSkipLast.rawValue
guard let ctx = CGContext(
  data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
  space: cs, bitmapInfo: bitmapInfo
) else { fatalError("contexte") }

// Origine en haut à gauche (y vers le bas).
ctx.translateBy(x: 0, y: S)
ctx.scaleBy(x: 1, y: -1)
ctx.setAllowsAntialiasing(true)

if let tile {
  ctx.addPath(
    CGPath(
      roundedRect: tile.rect, cornerWidth: tile.radius, cornerHeight: tile.radius,
      transform: nil))
  ctx.setFillColor(ink)
  ctx.fillPath()
}

for (i, cell) in mark.cells.enumerated() {
  let color = i == 4 ? centreColor : cellColor
  guard let color else { continue }  // centre évidé du monochrome
  ctx.setFillColor(color)
  ctx.fill(cell)
}

guard let image = ctx.makeImage() else { fatalError("image") }
let url = URL(fileURLWithPath: outPath) as CFURL
guard let dst = CGImageDestinationCreateWithURL(url, UTType.png.identifier as CFString, 1, nil)
else { fatalError("destination") }
CGImageDestinationAddImage(dst, image, nil)
if !CGImageDestinationFinalize(dst) { fatalError("écriture") }
print("écrit \(outPath) (\(size) px, \(mode))")
