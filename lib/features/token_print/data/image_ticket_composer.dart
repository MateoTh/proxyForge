import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../domain/auto_levels.dart';
import '../domain/dither.dart';
import '../domain/models/mono_bitmap.dart';
import '../domain/models/token_art.dart';
import '../domain/ports/ticket_composer.dart';
import '../domain/ticket_text.dart';

/// Ticket au format carte, **384 × 536 points** (48 × 67 mm à 203 dpi),
/// EN-003 AC-3 :
///
/// ```
/// ┌ cadre 2 ─────────────────────────┐
/// │ Nom (48 px, repli 24, puis ...)   │
/// │ illustration tramée, 364 de large │  ← prend la hauteur restante,
/// │ (recadrée au centre)              │    120 points au moins
/// │ Ligne de type (24, repli 14)      │
/// │ ───────────────────────────────── │  ← si texte de règles
/// │ Texte de règles (24, ou 14 > 4 l.)│
/// │                              1/1  │  ← F/E en 48 px, si présentes
/// └───────────────────────────────────┘
/// ```
class ImageTicketComposer implements TicketComposer {
  const ImageTicketComposer({this.mode = DitherMode.atkinson});

  final DitherMode mode;

  static const int width = 384;
  static const int height = 536;
  static const int border = 2;
  static const int padding = 8;
  static const int inset = border + padding;
  static const int innerWidth = width - 2 * inset;
  static const int gap = 6;

  /// Le trait de séparation et son blanc, au-dessus du texte de règles.
  static const int separator = 4;
  static const int minArtHeight = 120;
  static const int maxLargeRulesLines = 4;

  /// Géométrie du ticket d'un jeton, sans l'illustration.
  static TicketLayout layoutOf(TokenArt art) {
    final (name, nameFont) = _fit(art.name, [img.arial48, img.arial24]);
    final (type, typeFont) = _fit(art.typeLine, [img.arial24, img.arial14]);
    final pt = art.hasPowerToughness
        ? ticketText('${art.power}/${art.toughness}')
        : null;
    final ptBlock = pt == null ? 0 : gap + img.arial48.lineHeight;
    final fixed =
        2 * inset + nameFont.lineHeight + gap + gap + typeFont.lineHeight;

    final rules = art.oracleText == null ? '' : ticketRules(art.oracleText!);
    var rulesFont = img.arial24;
    var lines = rules.isEmpty ? const <String>[] : _wrap(rules, rulesFont);
    if (lines.length > maxLargeRulesLines) {
      rulesFont = img.arial14;
      lines = _wrap(rules, rulesFont);
    }
    if (lines.isNotEmpty) {
      final room = height - fixed - ptBlock - minArtHeight - gap - separator;
      final maxLines = math.max(1, room ~/ rulesFont.lineHeight);
      if (lines.length > maxLines) {
        lines = [
          ...lines.take(maxLines - 1),
          _ellipsize(lines[maxLines - 1], rulesFont, force: true),
        ];
      }
    }
    final rulesBlock = lines.isEmpty
        ? 0
        : gap + separator + lines.length * rulesFont.lineHeight;

    final artTop = inset + nameFont.lineHeight + gap;
    final artHeight = height - fixed - rulesBlock - ptBlock;
    final typeTop = artTop + artHeight + gap;
    final rulesTop = lines.isEmpty
        ? null
        : typeTop + typeFont.lineHeight + gap + separator;
    return TicketLayout(
      name: name,
      nameFont: nameFont,
      artTop: artTop,
      artHeight: artHeight,
      type: type,
      typeFont: typeFont,
      typeTop: typeTop,
      rulesLines: lines,
      rulesFont: rulesFont,
      rulesTop: rulesTop,
      powerToughness: pt,
      ptTop: pt == null ? null : height - inset - img.arial48.lineHeight,
    );
  }

  /// Hors du fil d'interface (FT-071 AC-6) : décodage, tramage et texte
  /// prennent quelques centaines de millisecondes.
  @override
  Future<MonoBitmap> compose(TokenArt art, Uint8List artBytes) {
    final mode = this.mode;
    return Isolate.run(
      () => ImageTicketComposer(mode: mode).composeSync(art, artBytes),
    );
  }

  @override
  Future<Uint8List> png(MonoBitmap bitmap) => Isolate.run(() => toPng(bitmap));

  /// Calcul direct de [compose], sur le fil appelant.
  MonoBitmap composeSync(TokenArt art, Uint8List artBytes) {
    final decoded = _decode(artBytes);
    final l = layoutOf(art);
    final artMono = _ditheredArt(decoded, l.artHeight);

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
    void text(String s, img.BitmapFont font, int x, int y) =>
        img.drawString(canvas, s, font: font, x: x, y: y, color: black);
    text(l.name, l.nameFont, inset, inset);
    text(l.type, l.typeFont, inset, l.typeTop);
    final rulesTop = l.rulesTop;
    if (rulesTop != null) {
      final line = rulesTop - separator + 1;
      img.drawLine(
        canvas,
        x1: inset,
        y1: line,
        x2: width - inset - 1,
        y2: line,
        color: black,
      );
      for (var i = 0; i < l.rulesLines.length; i++) {
        text(
          l.rulesLines[i],
          l.rulesFont,
          inset,
          rulesTop + i * l.rulesFont.lineHeight,
        );
      }
    }
    final pt = l.powerToughness;
    if (pt != null) {
      text(
        pt,
        img.arial48,
        width - inset - _measure(pt, img.arial48),
        l.ptTop!,
      );
    }

    final out = MonoBitmap(width, height);
    for (final p in canvas) {
      if (p.luminance < 128) out.set(p.x, p.y, true);
    }
    for (var y = 0; y < l.artHeight; y++) {
      for (var x = 0; x < innerWidth; x++) {
        out.set(inset + x, l.artTop + y, artMono.isBlack(x, y));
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

  /// Remplit 364 × [boxHeight] : mise à l'échelle qui couvre la zone,
  /// contraste étiré sur toute l'illustration, recadrage au centre, tramage.
  MonoBitmap _ditheredArt(img.Image source, int boxHeight) {
    final scale = math.max(
      innerWidth / source.width,
      boxHeight / source.height,
    );
    final w = math.max(innerWidth, (source.width * scale).ceil());
    final h = math.max(boxHeight, (source.height * scale).ceil());
    final resized = img.copyResize(
      source,
      width: w,
      height: h,
      interpolation: img.Interpolation.average,
    );
    final full = Uint8List(w * h);
    for (final p in resized) {
      full[p.y * w + p.x] = (p.luminanceNormalized * 255).round();
    }
    final levelled = autoLevels(full);
    final x0 = (w - innerWidth) ~/ 2;
    final y0 = (h - boxHeight) ~/ 2;
    final luma = Uint8List(innerWidth * boxHeight);
    for (var y = 0; y < boxHeight; y++) {
      final from = (y0 + y) * w + x0;
      luma.setRange(y * innerWidth, (y + 1) * innerWidth, levelled, from);
    }
    return dither(luma, innerWidth, boxHeight, mode: mode);
  }

  /// Première police où le texte tient, sinon la dernière avec troncature.
  static (String, img.BitmapFont) _fit(String raw, List<img.BitmapFont> fonts) {
    final text = ticketText(raw);
    for (final font in fonts) {
      if (_measure(text, font) <= innerWidth) return (text, font);
    }
    return (_ellipsize(text, fonts.last), fonts.last);
  }

  /// Coupe [text] pour que `text...` tienne ; [force] ajoute `...` même
  /// s'il tient déjà (ligne suivante supprimée).
  static String _ellipsize(
    String text,
    img.BitmapFont font, {
    bool force = false,
  }) {
    if (!force && _measure(text, font) <= innerWidth) return text;
    var cut = text;
    while (cut.isNotEmpty && _measure('$cut...', font) > innerWidth) {
      cut = cut.substring(0, cut.length - 1);
    }
    return '${cut.trimRight()}...';
  }

  /// Retour à la ligne au mot ; un mot trop long seul est tronqué.
  static List<String> _wrap(String text, img.BitmapFont font) {
    final lines = <String>[];
    for (final paragraph in text.split('\n')) {
      var current = '';
      for (final word in paragraph.split(' ')) {
        if (word.isEmpty) continue;
        final candidate = current.isEmpty ? word : '$current $word';
        if (_measure(candidate, font) <= innerWidth) {
          current = candidate;
        } else {
          if (current.isNotEmpty) lines.add(current);
          current = _ellipsize(word, font);
        }
      }
      if (current.isNotEmpty) lines.add(current);
    }
    return lines;
  }

  static int _measure(String text, img.BitmapFont font) {
    var w = 0;
    for (final unit in text.codeUnits) {
      w += font.characters[unit]?.xAdvance ?? 0;
    }
    return w;
  }
}

/// Géométrie d'un ticket (EN-003), en points depuis le haut.
class TicketLayout {
  const TicketLayout({
    required this.name,
    required this.nameFont,
    required this.artTop,
    required this.artHeight,
    required this.type,
    required this.typeFont,
    required this.typeTop,
    required this.rulesLines,
    required this.rulesFont,
    required this.rulesTop,
    required this.powerToughness,
    required this.ptTop,
  });

  final String name;
  final img.BitmapFont nameFont;
  final int artTop;
  final int artHeight;
  final String type;
  final img.BitmapFont typeFont;
  final int typeTop;
  final List<String> rulesLines;
  final img.BitmapFont rulesFont;

  /// Haut de la première ligne de règles, `null` sans texte de règles.
  final int? rulesTop;
  final String? powerToughness;
  final int? ptTop;

  bool get rulesSmall => identical(rulesFont, img.arial14);
}
