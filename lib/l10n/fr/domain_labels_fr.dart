// FT-130 L4 : le français des libellés du domaine (langues des cartes,
// dos livrés), déplacé tel quel depuis
// features/forge/domain/models/card_language.dart et print_settings.dart
// (I1). Le domaine les garde comme getters (les tests du domaine les
// lisent) ; les écrans passent par AppStrings.
import '../../features/forge/domain/models/card_language.dart';
import '../../features/forge/domain/models/print_settings.dart';

/// Nom (réglage), adjectif (« impression française ») et tournure
/// (« en français ») d'une langue des cartes.
({String label, String adjective, String inLabel}) cardLanguageFr(
  CardLanguage language,
) => switch (language) {
  CardLanguage.en => (
    label: 'Anglais',
    adjective: 'anglaise',
    inLabel: 'en anglais',
  ),
  CardLanguage.fr => (
    label: 'Français',
    adjective: 'française',
    inLabel: 'en français',
  ),
  CardLanguage.de => (
    label: 'Allemand',
    adjective: 'allemande',
    inLabel: 'en allemand',
  ),
  CardLanguage.it => (
    label: 'Italien',
    adjective: 'italienne',
    inLabel: 'en italien',
  ),
  CardLanguage.es => (
    label: 'Espagnol',
    adjective: 'espagnole',
    inLabel: 'en espagnol',
  ),
  CardLanguage.pt => (
    label: 'Portugais',
    adjective: 'portugaise',
    inLabel: 'en portugais',
  ),
  CardLanguage.ja => (
    label: 'Japonais',
    adjective: 'japonaise',
    inLabel: 'en japonais',
  ),
  CardLanguage.ko => (
    label: 'Coréen',
    adjective: 'coréenne',
    inLabel: 'en coréen',
  ),
  CardLanguage.ru => (label: 'Russe', adjective: 'russe', inLabel: 'en russe'),
  CardLanguage.zhs => (
    label: 'Chinois simplifié',
    adjective: 'en chinois simplifié',
    inLabel: 'en chinois simplifié',
  ),
  CardLanguage.zht => (
    label: 'Chinois traditionnel',
    adjective: 'en chinois traditionnel',
    inLabel: 'en chinois traditionnel',
  ),
};

/// Nom d'un dos livré avec l'app (FT-030).
String backPresetLabelFr(BackPreset preset) => switch (preset) {
  BackPreset.classic => 'Officiel',
  BackPreset.classicPlain => 'Classique uni',
  BackPreset.proxy => 'Proxy',
};
