import 'models/card_language.dart';

/// Slug Gatherer d'une carte (FT-082), relevé le 2026-12-01 : nom **anglais**
/// de la face avant, en minuscules, accents gardés, ponctuation retirée,
/// espaces → `-` (`Karn, Scion of Urza` → `karn-scion-of-urza`,
/// `Lórien Revealed` → `lórien-revealed`). Un slug faux donne 404.
String gathererSlug(String name) => name
    .split(' // ')
    .first
    .toLowerCase()
    .replaceAll(RegExp(r'[^\p{L}\p{N}\s-]', unicode: true), '')
    .trim()
    .replaceAll(RegExp(r'\s+'), '-');

/// Locale Gatherer d'une langue d'impression (FT-082) ; `null` : anglais, ou
/// locale pas encore vérifiée (pt, ko, ru, zh : 404 sur FDN le 2026-12-01).
String? gathererLocale(CardLanguage language) => switch (language) {
  CardLanguage.fr => 'fr-fr',
  CardLanguage.de => 'de-de',
  CardLanguage.es => 'es-es',
  CardLanguage.it => 'it-it',
  CardLanguage.ja => 'ja-jp',
  _ => null,
};

/// Page Gatherer d'une impression dans une locale :
/// `https://gatherer.wizards.com/{SET}/{locale}/{numéro}/{slug}`.
Uri gathererPage({
  required String set,
  required String number,
  required String locale,
  required String name,
}) => Uri.https(
  'gatherer.wizards.com',
  '/${set.toUpperCase()}/$locale/$number/${gathererSlug(name)}',
);
