import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/decklist_parse_result.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';

/// FT-092 : brouillon de decklist et libellés de l'écran Repos desktop
/// (`refs/maquette/forge-2-desktop-flux.dc.html`, R1, R2, X1).
void main() {
  group('FT-092 AC-4 / AC-5 — brouillon de decklist', () {
    test('AC-4 - une ligne non reconnue', () {
      final draft = decklistDraft(
        '1 Kambal, Profiteering Mayor (OTJ) 211\n'
        '4 Lightning Bolt (2ED) 162\n'
        'SB: 1 Deadly Dispute',
      );
      expect(draft.cardCount, 5);
      expect(draft.hasCards, isTrue);
      expect(draft.noCardRecognized, isFalse);
      expect(draft.unrecognized, const [
        UnrecognizedLine(lineNumber: 3, raw: 'SB: 1 Deadly Dispute'),
      ]);

      final notice = unrecognizedNotice(draft.unrecognized)!;
      expect(notice.lead, 'Ligne 3 non reconnue :');
      expect(notice.detail, 'SB: 1 Deadly Dispute');
    });

    test('AC-4 - plusieurs lignes non reconnues, cinq numéros au plus', () {
      final draft = decklistDraft(
        '1 Sol Ring (C21) 263\n'
        'Deck\n'
        '1 Arcane Signet (CMR) 297\n'
        'Sideboard\n'
        'a\n'
        'b\n'
        'c\n'
        '1 Command Tower (CMR) 350\n'
        'd',
      );
      expect(draft.unrecognized.map((l) => l.lineNumber), [2, 4, 5, 6, 7, 9]);

      final six = unrecognizedNotice(draft.unrecognized)!;
      expect(six.lead, '6 lignes non reconnues :');
      expect(six.detail, '2, 4, 5, 6, 7…');

      final two = unrecognizedNotice(draft.unrecognized.take(2).toList())!;
      expect(two.lead, '2 lignes non reconnues :');
      expect(two.detail, '2, 4');
    });

    test('AC-4 - aucune ligne non reconnue, aucun message', () {
      expect(unrecognizedNotice(const []), isNull);
    });

    test('AC-5 - aucune carte reconnue', () {
      final draft = decklistDraft(
        'https://moxfield.com/decks/kambal-aristocrates',
      );
      expect(draft.cardCount, 0);
      expect(draft.hasCards, isFalse);
      expect(draft.noCardRecognized, isTrue);
    });

    test('AC-5 - le champ vide n\'est pas une erreur', () {
      for (final text in ['', '   \n  ']) {
        final draft = decklistDraft(text);
        expect(draft.cardCount, 0, reason: '«$text»');
        expect(draft.unrecognized, isEmpty);
        expect(draft.noCardRecognized, isFalse);
        expect(draft.hasCards, isFalse);
      }
    });

    test('AC-6 - les jetons de la section // Jetons comptent', () {
      final draft = decklistDraft(
        '1 Sol Ring (C21) 263\n// Jetons\n2 Treasure (TAFR) 15',
      );
      expect(draft.cardCount, 3);
    });
  });

  group('FT-092 AC-6 — étiquette et légende de la planche', () {
    test('AC-6 - étiquette au singulier et au pluriel', () {
      expect(recognizedCardsLabel(1), '1 carte reconnue');
      expect(recognizedCardsLabel(23), '23 cartes reconnues');
    });

    test('AC-6 - légende Massicot A4, comme la maquette', () {
      expect(
        sheetLegend(
          const PrintSettings(paper: PaperSize.a4, bleed: Bleed.none),
        ),
        'Massicot · A4 · 9 cartes 63 × 88 mm',
      );
    });

    test('AC-6 - la légende suit la découpe et le papier', () {
      expect(
        sheetLegend(
          const PrintSettings(
            paper: PaperSize.a4,
            bleed: Bleed.none,
            cutLayout: CutLayout.press,
          ),
        ),
        'Presse · A4 · 8 cartes 63 × 88 mm',
      );
      expect(
        sheetLegend(
          const PrintSettings(
            paper: PaperSize.a3,
            cutLayout: CutLayout.silhouette,
          ),
        ),
        'Silhouette · A3 · 16 cartes 63 × 88 mm',
      );
      // Défaut de l'app : A3, fond perdu 1 mm, Massicot.
      expect(
        sheetLegend(const PrintSettings()),
        'Massicot · A3 · 18 cartes 63 × 88 mm',
      );
    });
  });

  test('FT-092 AC-2 / AC-5 - copy figée', () {
    expect(changeArtworksLabel, 'Changer les artworks');
    expect(noCardRecognizedLead, 'Aucune carte reconnue.');
    expect(
      noCardRecognizedHelp,
      ' Une carte par ligne : quantité, nom, (SET) et numéro — par exemple ',
    );
    expect(noCardRecognizedExample, '4 Lightning Bolt (2ED) 162');
    expect(
      decklistHintLines,
      const [
        '1 Kambal, Profiteering Mayor (OTJ) 211',
        '4 Lightning Bolt (2ED) 162',
        '…',
        'Une carte par ligne : quantité, nom, (SET) et numéro.',
      ],
    );
  });
}
