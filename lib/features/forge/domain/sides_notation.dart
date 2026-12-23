import 'models/print_settings.dart';

/// Suffixe « côtés à imprimer » d'une ligne (FT-139) : l'exception de
/// ses exemplaires au réglage « Cartes à deux côtés » du deck. Écrit en français, comme
/// `[perso: …]` ; lu sans casse ni accents, en français ou en anglais.
final RegExp _tag = RegExp(
  r'\[\s*(?:co\u0302?te\u0301?s|c\u00f4t\u00e9s|c\u00f4tes|cot\u00e9s|sides)'
  r'\s*:\s*([^\]]*?)\s*\]',
  caseSensitive: false,
);

final RegExp _tagWithSpace = RegExp(
  '\\s*${_tag.pattern}',
  caseSensitive: false,
);

const Map<TwoSidedPrint, String> _written = {
  TwoSidedPrint.front: 'avant',
  TwoSidedPrint.back: 'arrière',
  TwoSidedPrint.both: 'les deux',
};

const Map<String, TwoSidedPrint> _read = {
  'avant': TwoSidedPrint.front,
  'arriere': TwoSidedPrint.back,
  'les deux': TwoSidedPrint.both,
  'front': TwoSidedPrint.front,
  'back': TwoSidedPrint.back,
  'both': TwoSidedPrint.both,
};

/// ` [côtés: avant]`, à ajouter en fin de ligne.
String sidesTag(TwoSidedPrint sides) => ' [côtés: ${_written[sides]}]';

/// La valeur portée par les suffixes [tags] d'une ligne (la dernière connue
/// gagne) ; `null` sans suffixe, ou si aucune valeur n'est connue.
TwoSidedPrint? readSidesTags(String tags) {
  TwoSidedPrint? out;
  for (final m in _tag.allMatches(tags)) {
    final value = m
        .group(1)!
        .toLowerCase()
        .replaceAll('è', 'e')
        .replaceAll('\u0300', '')
        .replaceAll(RegExp(r'\s+'), ' ');
    out = _read[value] ?? out;
  }
  return out;
}

/// Les suffixes [tags] sans `[côtés: …]` ; [keepUnknown] garde ceux dont la
/// valeur n'est pas connue.
String withoutSidesTags(String tags, {bool keepUnknown = false}) =>
    tags.replaceAllMapped(
      _tagWithSpace,
      (m) => keepUnknown && readSidesTags(m[0]!) == null ? m[0]! : '',
    );
