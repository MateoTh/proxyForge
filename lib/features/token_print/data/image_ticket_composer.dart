import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../domain/dither.dart';
import '../domain/models/mono_bitmap.dart';
import '../domain/models/token_art.dart';
import '../domain/ports/ticket_composer.dart';
import '../domain/ticket_text.dart';

/// Ticket mini-carte de 384 points (48 mm à 203 dpi), EN-002 AC-4 :
///
/// ```
/// ┌ cadre 2 ─────────────────────────┐
/// │ marge 8                           │
/// │ Nom (48 px, repli 24, puis ...)   │
/// │ illustration tramée, 364 de large │
/// │ Ligne de type (24, repli 14)      │
/// │                              1/1  │  ← F/E en 48 px, si présentes
/// └───────────────────────────────────┘
/// ```
class ImageTicketComposer implements TicketComposer {
  const ImageTicketComposer({this.mode = DitherMode.atkinson});

  final DitherMode mode;

  static const int width = 384;
  static const int border = 2;
  static const int padding = 8;
  static const int inset = border + padding;
  static const int innerWidth = width - 2 * inset;
  static const int gap = 6;

  /// Haut de l'illustration selon la taille du nom.
  static int artTop({required bool nameLarge}) =>
      inset + (nameLarge ? img.arial48 : img.arial24).lineHeight + gap;

  @override
  Future<MonoBitmap> compose(TokenArt art, Uint8List artBytes) async {
    final decoded = _decode(artBytes);
    final artHeight = (innerWidth * decoded.height / decoded.width).round();
    final artMono = _ditheredArt(decoded, artHeight);

    final (name, nameFont) = _fit(art.name, [img.arial48, img.arial24]);
    final (type, typeFont) = _fit(art.typeLine, [img.arial24, img.arial14]);
    final pt = art.hasPowerToughness
        ? ticketText('${art.power}/${art.toughness}')
        : null;

    final top = artTop(nameLarge: identical(nameFont, img.arial48));
    final typeY = top + artHeight + gap;
    final ptY = typeY + typeFont.lineHeight + gap;
    final height =
        (pt == null ? ptY - gap : ptY + img.arial48.lineHeight) + inset;

    final canvas = img.Image(width: width, height: height, numChannels: 3)
      ..clear(img.ColorUint8.rgb(255, 255, 255));
    final black = img.ColorUint8.rgb(0, 0, 0);
    for (var i = 0; i < border; i++) {
      img.drawRect(
        canvas,
        x1: i,
        y1: i,
        x2: width - 1 - i,
        y2: height - 1 - i,
        color: black,
      );
    }
    img.drawString(
      canvas,
      name,
      font: nameFont,
      x: inset,
      y: inset,
      color: black,
    );
    img.drawString(
      canvas,
      type,
      font: typeFont,
      x: inset,
      y: typeY,
      color: black,
    );
    if (pt != null) {
      final ptWidth = _measure(pt, img.arial48);
      img.drawString(
        canvas,
        pt,
        font: img.arial48,
        x: width - inset - ptWidth,
        y: ptY,
        color: black,
      );
    }

    final out = MonoBitmap(width, height);
    for (final p in canvas) {
      if (p.luminance < 128) out.set(p.x, p.y, true);
    }
    for (var y = 0; y < artHeight; y++) {
      for (var x = 0; x < innerWidth; x++) {
        out.set(inset + x, top + y, artMono.isBlack(x, y));
      }
    }
    return out;
  }

  /// Aperçu PNG du ticket (noir sur blanc), pour l'écran et les preuves.
  static Uint8List toPng(MonoBitmap bitmap) {
    final image = img.Image(
      width: bitmap.width,
      height: bitmap.height,
      numChannels: 3,
    );
    for (final p in image) {
      final v = bitmap.isBlack(p.x, p.y) ? 0 : 255;
      p.setRgb(v, v, v);
    }
    return img.encodePng(image);
  }

  static img.Image _decode(Uint8List bytes) {
    img.Image? decoded;
    try {
      decoded = img.decodeImage(bytes);
    } on Object {
      decoded = null;
    }
    if (decoded == null || decoded.width == 0 || decoded.height == 0) {
      throw const TicketFailure('illustration illisible');
    }
    return decoded;
  }

  MonoBitmap _ditheredArt(img.Image source, int height) {
    final resized = img.copyResize(
      source,
      width: innerWidth,
      height: height,
      interpolation: img.Interpolation.average,
    );
    final luma = Uint8List(innerWidth * height);
    for (final p in resized) {
      luma[p.y * innerWidth + p.x] = p.luminanceNormalized * 255 ~/ 1;
    }
    return dither(luma, innerWidth, height, mode: mode);
  }

  /// Première police où le texte tient, sinon la dernière avec troncature.
  static (String, img.BitmapFont) _fit(String raw, List<img.BitmapFont> fonts) {
    final text = ticketText(raw);
    for (final font in fonts) {
      if (_measure(text, font) <= innerWidth) return (text, font);
    }
    final font = fonts.last;
    var cut = text;
    while (cut.isNotEmpty && _measure('$cut...', font) > innerWidth) {
      cut = cut.substring(0, cut.length - 1);
    }
    return ('${cut.trimRight()}...', font);
  }

  static int _measure(String text, img.BitmapFont font) {
    var w = 0;
    for (final unit in text.codeUnits) {
      w += font.characters[unit]?.xAdvance ?? 0;
    }
    return w;
  }
}
