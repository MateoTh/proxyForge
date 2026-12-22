// FT-137 L2 : the English of the layout list and editor (agent's proposal,
// to be read by Matéo; glossary of FT-130: « Massicot » = Paper trimmer).
import '../../features/forge/domain/models/layout_check.dart';
import '../../features/forge/domain/models/print_settings.dart';
import '../../features/forge/domain/models/print_plan.dart';
import '../layout_numbers.dart';
import '../layout_strings.dart';

mixin LayoutStringsEn implements LayoutStrings {
  @override
  String get layoutRowLabel => 'Layout';
  @override
  String get myLayoutsLegend => 'My layouts';
  @override
  String get newLayoutRow => 'New layout…';

  String _orientation(PageOrientation o) =>
      o == PageOrientation.portrait ? 'portrait' : 'landscape';

  @override
  String layoutSummary(
    PaperSize paper,
    PageOrientation orientation,
    String shape,
    int cards,
  ) =>
      '${paper.label} ${_orientation(orientation)} · $shape · $cards '
      '${cards > 1 ? 'cards' : 'card'}';
  @override
  String layoutForPaper(PaperSize paper) => 'for ${paper.label}';
  @override
  String layoutTooLarge(String game) => 'too large for $game';
  @override
  String get layoutEditTooltip => 'Edit';
  @override
  String get layoutDuplicateTooltip => 'Duplicate';
  @override
  String get layoutDeleteTooltip => 'Delete';
  @override
  String get layoutDuplicateToEdit => 'Duplicate to edit';
  @override
  String get layoutMobileNote =>
      'To create or edit a layout: on a computer, in proxyforge Desktop or '
      'on the web.';
  @override
  String layoutCopyName(String origin) => '$origin — copy';

  @override
  String get newLayoutTitle => 'New layout';
  @override
  String get layoutNameLabel => 'Name';
  @override
  String get layoutOriginLabel => 'Start from a copy of';
  @override
  String get layoutPaperLabel => 'Paper';
  @override
  String get layoutPaperChosen => 'the one chosen in Print';
  @override
  String get layoutPaperNote =>
      'The layout is made for this paper and keeps it. The original is not '
      'changed.';
  @override
  String get layoutCancel => 'Cancel';
  @override
  String get layoutCreateAndEdit => 'Create and edit';

  @override
  String get layoutBackTooltip => 'Back to Settings';
  @override
  String get layoutNameField => 'Layout name';
  @override
  String layoutCopyOf(String origin) => 'copy of $origin';
  @override
  String get layoutDuplicate => 'Duplicate';
  @override
  String get layoutDelete => 'Delete';
  @override
  String get emptySlot => 'empty';
  @override
  String slotLabel(int number) => 'Slot $number';
  @override
  String gridLegend(
    PaperSize paper,
    PageOrientation orientation,
    double width,
    double height,
  ) =>
      '${paper.label} ${_orientation(orientation)} · grid '
      '${decimalEn(width)} × ${decimalEn(height)} mm, bleed included';

  @override
  String cardsPerSheet(int cards) =>
      '$cards ${cards > 1 ? 'cards' : 'card'} per sheet';
  @override
  String cardsReminder(double width, double height, Bleed bleed) =>
      '${decimalEn(width)} × ${decimalEn(height)} mm cards. Bleed: '
      '${decimalEn(bleed.mm)} mm, set in Print.';
  @override
  String get orientationLabel => 'Orientation';
  @override
  String orientationValue(PageOrientation orientation) =>
      orientation == PageOrientation.portrait ? 'Portrait' : 'Landscape';
  @override
  String get columnsLabel => 'Columns';
  @override
  String get rowsLabel => 'Rows';
  @override
  String get gapXLabel => 'Gap between columns';
  @override
  String get gapYLabel => 'Gap between rows';
  @override
  String get offsetLegend => 'Grid offset';
  @override
  String get offsetXLabel => 'Horizontal';
  @override
  String get offsetYLabel => 'Vertical';
  @override
  String get gridCentred => 'Centred on the sheet.';
  @override
  String get recentre => 'Recentre';
  @override
  String get keyboardNote =>
      'Type to the nearest 0.05 mm; − and + step by 0.5 mm.';
  @override
  String signedMm(double mm) => '${signFor(mm)}${decimalEn(mm.abs())} mm';
  @override
  String gapMm(double mm) => '${decimalEn(mm)} mm';
  @override
  double? parseMm(String text) => parseDecimal(text);
  @override
  String get emptySlotsLabel => 'Empty slots';
  @override
  String get emptySlotsNone => 'None';
  @override
  String emptySlotsSummary(List<int> numbers) => numbers.length == 1
      ? '1 empty: no. ${numbers.single}'
      : '${numbers.length} empty: nos. ${numbers.join(', ')}';
  @override
  String get fillAll => 'Fill all';
  @override
  String get emptySlotsHint => 'Click a slot on the sheet to leave it empty.';

  @override
  String get layoutSaved => 'Saved';
  @override
  String get layoutUnsaved => 'Unsaved changes';
  @override
  String get layoutFixOverflow => 'Fix the overflow to save.';
  @override
  String get layoutSave => 'Save';
  @override
  String get layoutNameEmpty => 'Give the layout a name.';
  @override
  String get layoutNameTaken => 'This name is already taken.';

  String _sides(Overflow o) => [
    if (o.left > 0) '${decimalEn(o.left)} mm on the left',
    if (o.right > 0) '${decimalEn(o.right)} mm on the right',
    if (o.top > 0) '${decimalEn(o.top)} mm at the top',
    if (o.bottom > 0) '${decimalEn(o.bottom)} mm at the bottom',
  ].join(', ');

  @override
  String sheetOverflow(Overflow overflow) =>
      'The grid runs off the sheet: ${_sides(overflow)}.';
  @override
  String get sheetOverflowAdvice =>
      'Reduce the columns, gaps or offset, or change the orientation.';
  @override
  String printableOverflow(Overflow overflow) =>
      'The grid runs past the printable area: ${_sides(overflow)}.';
  @override
  String get printableOverflowAdvice =>
      'The printer may crop these edges. You can still save.';
  @override
  String marksOverflow(Overflow overflow) =>
      'The grid leaves the registration-mark area: ${_sides(overflow)}.';

  @override
  String get deleteLayoutTitle => 'Delete this layout?';
  @override
  String deleteCurrentLayoutBody(String name, String fallback) =>
      '“$name” is the current layout. After deleting it, printing goes back '
      'to $fallback.';
  @override
  String layoutDeleted(String name) => '“$name” deleted';
  @override
  String get discardTitle => 'Discard changes?';
  @override
  String discardBody(String name) => 'Changes to “$name” are not saved.';
  @override
  String get keepEditing => 'Keep editing';
  @override
  String get discardChanges => 'Discard';

  @override
  String get silhouetteMarksLegend => 'Silhouette marks';
  @override
  String get silhouetteMarksNote =>
      'Fixed marks: the cards stay inside their area.';
  @override
  String get cutFileOnlyA4 => 'Cut file: A4 only, for 63 × 88 mm cards.';
  @override
  String get exportCutFile => 'Export the cut file (.studio3)';
  @override
  String get cutFileSaved => 'Cut file saved';
  @override
  String get cutFileFailed => 'The cut file could not be written.';
  @override
  String get calibrationOffsetNote =>
      'Printed sheet only: the cut file keeps the grid centred.';
}
