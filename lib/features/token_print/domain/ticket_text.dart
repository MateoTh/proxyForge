/// Texte du ticket en ASCII imprimable : les polices bitmap du ticket n'ont
/// que ces glyphes (EN-002 AC-3).
String ticketText(String input) {
  final out = StringBuffer();
  for (final rune in input.runes) {
    final ch = String.fromCharCode(rune);
    if (rune >= 0x20 && rune < 0x7F) {
      out.write(ch);
    } else {
      out.write(_table[ch] ?? '?');
    }
  }
  return out.toString();
}

/// Texte de règles (EN-003) : symboles `{X}` → `(X)`, puis [ticketText]
/// ligne par ligne (les retours à la ligne restent).
String ticketRules(String input) => input
    .replaceAllMapped(RegExp(r'\{([^}]+)\}'), (m) => '(${m[1]})')
    .split('\n')
    .map(ticketText)
    .join('\n');

const _table = <String, String>{
  '—': '-', '–': '-', '‐': '-', '−': '-', //
  '’': "'", '‘': "'", '“': '"', '”': '"', '…': '...', //
  ' ': ' ', //
  'Æ': 'AE', 'æ': 'ae', 'Œ': 'OE', 'œ': 'oe', 'ß': 'ss', //
  'À': 'A', 'Á': 'A', 'Â': 'A', 'Ã': 'A', 'Ä': 'A', 'Å': 'A', //
  'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', //
  'Ç': 'C', 'ç': 'c', //
  'È': 'E', 'É': 'E', 'Ê': 'E', 'Ë': 'E', //
  'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', //
  'Ì': 'I', 'Í': 'I', 'Î': 'I', 'Ï': 'I', //
  'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i', //
  'Ñ': 'N', 'ñ': 'n', //
  'Ò': 'O', 'Ó': 'O', 'Ô': 'O', 'Õ': 'O', 'Ö': 'O', 'Ø': 'O', //
  'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', 'ø': 'o', //
  'Ù': 'U', 'Ú': 'U', 'Û': 'U', 'Ü': 'U', //
  'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u', //
  'Ý': 'Y', 'ý': 'y', 'ÿ': 'y', //
};
