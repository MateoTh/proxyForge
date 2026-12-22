// FT-137 L2 : nombres des dispositions (mm au 0,05 près), communs au
// français et à l'anglais.

/// « 1.25 », « 195 », « 0.5 » : deux décimales au plus, sans zéro final.
String decimalEn(double v) {
  final s = v.toStringAsFixed(2);
  return s.contains('.')
      ? s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '')
      : s;
}

/// « 1,25 », « 195 ».
String decimalFr(double v) => decimalEn(v).replaceAll('.', ',');

/// « + » devant un décalage positif, « − » devant un négatif, rien à 0.
String signFor(double mm) => mm > 0
    ? '+'
    : mm < 0
    ? '−'
    : '';

/// Nombre tapé dans un champ : virgule ou point, « + », « − » ou « - »,
/// unité « mm » facultative ; `null` s'il ne se lit pas.
double? parseDecimal(String text) {
  final t = text
      .trim()
      .replaceAll(RegExp(r'\s*mm$', caseSensitive: false), '')
      .replaceAll('−', '-')
      .replaceAll(',', '.')
      .replaceAll(' ', '');
  if (t.isEmpty) return null;
  return double.tryParse(t.startsWith('+') ? t.substring(1) : t);
}
