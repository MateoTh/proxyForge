// FT-130 : le français du lot token_print délègue au code français déplacé tel
// quel (I1).
import '../../features/token_print/presentation/mobile/token_print_formats.dart';
import '../token_print_strings.dart';
import 'mobile_formats_fr.dart' as f1;
import 'token_print_formats_fr.dart' as f4;

mixin TokenPrintStringsFr implements TokenPrintStrings {
  @override
  String get cancelLabel => f1.cancelLabel;
  @override
  String get retryLabel => f1.retryLabel;
  @override
  String get addToSeriesLabel => f4.addToSeriesLabel;
  @override
  String get artUnavailableLabel => f4.artUnavailableLabel;
  @override
  String get associatedPrinterSection => f4.associatedPrinterSection;
  @override
  String get backToSeriesLabel => f4.backToSeriesLabel;
  @override
  String get bluetoothDeniedBody => f4.bluetoothDeniedBody;
  @override
  String get bluetoothDeniedTitle => f4.bluetoothDeniedTitle;
  @override
  String get bluetoothOffBody => f4.bluetoothOffBody;
  @override
  String get bluetoothOffTitle => f4.bluetoothOffTitle;
  @override
  String get changePrinterLabel => f4.changePrinterLabel;
  @override
  String get choosePrinterLabel => f4.choosePrinterLabel;
  @override
  String get compatibleLabel => f4.compatibleLabel;
  @override
  String get connectedDeviceLabel => f4.connectedDeviceLabel;
  @override
  String get connectedLabel => f4.connectedLabel;
  @override
  String get connectedSuffix => f4.connectedSuffix;
  @override
  String get densityHelp => f4.densityHelp;
  @override
  String densityLabel(int index) => f4.densityLabel(index);
  @override
  String get densitySection => f4.densitySection;
  @override
  String get emptySeriesLabel => f4.emptySeriesLabel;
  @override
  String get forgetPrinterLabel => f4.forgetPrinterLabel;
  @override
  String gridTypeLine(String typeLine) => f4.gridTypeLine(typeLine);
  @override
  String illustrationCountLabel(int n) => f4.illustrationCountLabel(n);
  @override
  String get keepAppOpenLabel => f4.keepAppOpenLabel;
  @override
  String get lastUsedLabel => f4.lastUsedLabel;
  @override
  String nearbyDevicesLabel(int n) => f4.nearbyDevicesLabel(n);
  @override
  String get newSeriesLabel => f4.newSeriesLabel;
  @override
  String get noPrinterFoundBody => f4.noPrinterFoundBody;
  @override
  String get noPrinterFoundTitle => f4.noPrinterFoundTitle;
  @override
  String get noPrinterLabel => f4.noPrinterLabel;
  @override
  String get noTokenHelp => f4.noTokenHelp;
  @override
  String noTokenNamedLabel(String query) => f4.noTokenNamedLabel(query);
  @override
  String get openSettingsLabel => f4.openSettingsLabel;
  @override
  String get otherDevicesLabel => f4.otherDevicesLabel;
  @override
  String paperEstimateLabel(int tickets) => f4.paperEstimateLabel(tickets);
  @override
  String get paperNoteAfter => f4.paperNoteAfter;
  @override
  String get paperNoteBefore => f4.paperNoteBefore;
  @override
  String get paperNoteSize => f4.paperNoteSize;
  @override
  String get paperSection => f4.paperSection;
  @override
  String get pickerTitle => f4.pickerTitle;
  @override
  String get printAgainLabel => f4.printAgainLabel;
  @override
  String printCopyLabel(String name, int copy, int copies) =>
      f4.printCopyLabel(name, copy, copies);
  @override
  String printCounterUnit(int total) => f4.printCounterUnit(total);
  @override
  (String, String) printFailureCopy(
    PrintFailureKind kind,
    String printer,
    int current,
    int total,
  ) => f4.printFailureCopy(kind, printer, current, total);
  @override
  String get printLabel => f4.printLabel;
  @override
  String get printNowLabel => f4.printNowLabel;
  @override
  String get printPausedLabel => f4.printPausedLabel;
  @override
  String get printSettingsTitle => f4.printSettingsTitle;
  @override
  String get printTitle => f4.printTitle;
  @override
  String printedDetailLabel(int distinct, int tickets) =>
      f4.printedDetailLabel(distinct, tickets);
  @override
  String printedLabel(int tickets) => f4.printedLabel(tickets);
  @override
  String get quantityLabel => f4.quantityLabel;
  @override
  String get relaunchLabel => f4.relaunchLabel;
  @override
  String get removeLabel => f4.removeLabel;
  @override
  String get scanningLabel => f4.scanningLabel;
  @override
  String get scryfallDownBody => f4.scryfallDownBody;
  @override
  String get scryfallDownTitle => f4.scryfallDownTitle;
  @override
  String get searchLoadingLabel => f4.searchLoadingLabel;
  @override
  String seriesCountLabel(int tokens, int tickets) =>
      f4.seriesCountLabel(tokens, tickets);
  @override
  String get showStripLabel => f4.showStripLabel;
  @override
  String get stripNote => f4.stripNote;
  @override
  String stripSubtitleLabel(int tickets) => f4.stripSubtitleLabel(tickets);
  @override
  String get stripTitle => f4.stripTitle;
  @override
  String get ticketPreviewNote => f4.ticketPreviewNote;
  @override
  String get tokenSearchHint => f4.tokenSearchHint;
  @override
  String get unsupportedModelLabel => f4.unsupportedModelLabel;
}
