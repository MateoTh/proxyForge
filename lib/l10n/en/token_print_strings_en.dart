// FT-130 L3 : l'anglais de l'impression thermique des jetons (téléphone),
// écrit à la main (glossaire A4 : token, series ; « No paired printer »
// proposé en L1).
import '../../features/token_print/presentation/mobile/token_print_formats.dart';
import '../token_print_strings.dart';

String _plural(int n, String word) => n == 1 ? '1 $word' : '$n ${word}s';

mixin TokenPrintStringsEn implements TokenPrintStrings {
  @override
  String get cancelLabel => 'Cancel';
  @override
  String get retryLabel => 'Retry';

  // --- Recherche et série ---------------------------------------------------

  @override
  String get tokenSearchHint => 'Token name';
  @override
  String get searchLoadingLabel => 'Searching Scryfall...';
  @override
  String get emptySeriesLabel => 'Search for a token to start a series.';
  @override
  String noTokenNamedLabel(String query) => 'No token named “$query”';
  @override
  String get noTokenHelp => 'Search in French or English.';
  @override
  String get scryfallDownTitle => 'Scryfall unreachable';
  @override
  String get scryfallDownBody =>
      'api.scryfall.com isn’t responding. Check the connection.';
  @override
  String gridTypeLine(String typeLine) =>
      typeLine.startsWith('Token ') ? typeLine.substring(6) : typeLine;
  @override
  String illustrationCountLabel(int n) => _plural(n, 'artwork');
  @override
  String seriesCountLabel(int tokens, int tickets) =>
      '${_plural(tokens, 'token')} · ${_plural(tickets, 'ticket')}';
  @override
  String paperEstimateLabel(int tickets) =>
      '≈ ${tickets * paperCmPerTicket} cm of paper';
  @override
  String get printLabel => 'Print';
  @override
  String get showStripLabel => 'See the strip';
  @override
  String get removeLabel => 'Remove';

  // --- Aperçu d'un ticket ---------------------------------------------------

  @override
  String get quantityLabel => 'Quantity';
  @override
  String get addToSeriesLabel => 'Add to the series';
  @override
  String get printNowLabel => 'Print now';
  @override
  String get artUnavailableLabel => 'Illustration unavailable';
  @override
  String get ticketPreviewNote =>
      '48 × 67 mm ticket, black and white, shown as printed.';

  // --- Bande ----------------------------------------------------------------

  @override
  String get stripTitle => 'Strip to print';
  @override
  String stripSubtitleLabel(int tickets) =>
      '${_plural(tickets, 'ticket')} · ≈ ${tickets * paperCmPerTicket} cm';
  @override
  String get stripNote =>
      'Tickets 3 mm apart, a dotted cut line between each token.';

  // --- Imprimante -----------------------------------------------------------

  @override
  String get noPrinterLabel => 'No printer';
  @override
  String get connectedSuffix => ' connected';
  @override
  String get changePrinterLabel => 'Change';
  @override
  String get choosePrinterLabel => 'Choose';
  @override
  String get pickerTitle => 'Printer';
  @override
  String get scanningLabel => 'Searching...';
  @override
  String get compatibleLabel => 'Supported';
  @override
  String get connectedDeviceLabel => 'Supported · connected';
  @override
  String get unsupportedModelLabel => 'Unsupported model';
  @override
  String get otherDevicesLabel => 'Other devices';
  @override
  String nearbyDevicesLabel(int n) =>
      '${_plural(n, 'Bluetooth device')} nearby';
  @override
  String get relaunchLabel => 'Search again';
  @override
  String get bluetoothOffTitle => 'Turn on Bluetooth to find the printer';
  @override
  String get bluetoothOffBody =>
      'The search resumes as soon as Bluetooth is on.';
  @override
  String get bluetoothDeniedTitle => 'proxyforge has no access to Bluetooth';
  @override
  String get bluetoothDeniedBody =>
      'Allow Bluetooth access in the phone settings.';
  @override
  String get openSettingsLabel => 'Open settings';
  @override
  String get noPrinterFoundTitle => 'No printer found';
  @override
  String get noPrinterFoundBody => 'Turn the printer on and bring it closer.';

  // --- Impression -----------------------------------------------------------

  @override
  String get printTitle => 'Printing';
  @override
  String get keepAppOpenLabel => 'Keep the app open while printing.';
  @override
  String get printPausedLabel =>
      'The printer asked for a pause... Printing resumes automatically.';
  @override
  String printCounterUnit(int total) => total == 1 ? 'token' : 'tokens';
  @override
  String printCopyLabel(String name, int copy, int copies) =>
      '$name · $copy of $copies';
  @override
  String printedLabel(int tickets) =>
      tickets == 1 ? '1 token printed' : '$tickets tokens printed';
  @override
  String printedDetailLabel(int distinct, int tickets) =>
      '${distinct == 1 ? '1 distinct token' : '$distinct distinct tokens'}'
      ' · ≈ ${tickets * paperCmPerTicket} cm · ';
  @override
  String get printAgainLabel => 'Print again';
  @override
  String get newSeriesLabel => 'New series';
  @override
  String get backToSeriesLabel => 'Back to the series';
  @override
  (String, String) printFailureCopy(
    PrintFailureKind kind,
    String printer,
    int current,
    int total,
  ) => switch (kind) {
    PrintFailureKind.lost => (
      'Connection lost with $printer',
      'Printing stopped at token $current / $total. Bring the phone closer to '
          'the printer. The series is kept: “Retry” resumes at the first '
          'unprinted token.',
    ),
    PrintFailureKind.stalled => (
      'The printer stopped responding',
      '$printer stayed paused for more than 15 s. Check the paper and the '
          'lid.',
    ),
    PrintFailureKind.connect => (
      'Couldn’t connect to $printer',
      'The printer may be off or already connected to another phone.',
    ),
  };

  // --- Réglages d'impression ------------------------------------------------

  @override
  String get printSettingsTitle => 'Print settings';
  @override
  String get associatedPrinterSection => 'PAIRED PRINTER';
  @override
  String get lastUsedLabel => 'Last used';
  @override
  String get connectedLabel => 'Connected';
  @override
  String get forgetPrinterLabel => 'Forget this printer';
  @override
  String get densitySection => 'DARKNESS';
  @override
  String densityLabel(int index) => const ['Light', 'Medium', 'Dark'][index];
  @override
  String get densityHelp => 'Adjust to the paper.';
  @override
  String get paperSection => 'PAPER';
  @override
  String get paperNoteBefore => 'Ticket ';
  @override
  String get paperNoteSize => '48 × 67 mm';
  @override
  String get paperNoteAfter => ' · about 140 tokens per 10 m roll.';
}
