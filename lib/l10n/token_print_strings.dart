// FT-130 : textes du lot token_print (généré, puis relu).
import '../features/token_print/presentation/mobile/token_print_formats.dart';

abstract interface class TokenPrintStrings {
  String get cancelLabel;
  String get retryLabel;
  String get addToSeriesLabel;
  String get artUnavailableLabel;
  String get associatedPrinterSection;
  String get backToSeriesLabel;
  String get bluetoothDeniedBody;
  String get bluetoothDeniedTitle;
  String get bluetoothOffBody;
  String get bluetoothOffTitle;
  String get changePrinterLabel;
  String get choosePrinterLabel;
  String get compatibleLabel;
  String get connectedDeviceLabel;
  String get connectedLabel;
  String get connectedSuffix;
  String get densityHelp;
  String densityLabel(int index);
  String get densitySection;
  String get emptySeriesLabel;
  String get forgetPrinterLabel;
  String gridTypeLine(String typeLine);
  String illustrationCountLabel(int n);
  String get keepAppOpenLabel;
  String get lastUsedLabel;
  String nearbyDevicesLabel(int n);
  String get newSeriesLabel;
  String get noPrinterFoundBody;
  String get noPrinterFoundTitle;
  String get noPrinterLabel;
  String get noTokenHelp;
  String noTokenNamedLabel(String query);
  String get openSettingsLabel;
  String get otherDevicesLabel;
  String paperEstimateLabel(int tickets);
  String get paperNoteAfter;
  String get paperNoteBefore;
  String get paperNoteSize;
  String get paperSection;
  String get pickerTitle;
  String get printAgainLabel;
  String printCopyLabel(String name, int copy, int copies);
  String printCounterUnit(int total);
  (String, String) printFailureCopy(
    PrintFailureKind kind,
    String printer,
    int current,
    int total,
  );
  String get printLabel;
  String get printNowLabel;
  String get printPausedLabel;
  String get printSettingsTitle;
  String get printTitle;
  String printedDetailLabel(int distinct, int tickets);
  String printedLabel(int tickets);
  String get quantityLabel;
  String get relaunchLabel;
  String get removeLabel;
  String get scanningLabel;
  String get scryfallDownBody;
  String get scryfallDownTitle;
  String get searchLoadingLabel;
  String seriesCountLabel(int tokens, int tickets);
  String get showStripLabel;
  String get stripNote;
  String stripSubtitleLabel(int tickets);
  String get stripTitle;
  String get ticketPreviewNote;
  String get tokenSearchHint;
  String get unsupportedModelLabel;
}
