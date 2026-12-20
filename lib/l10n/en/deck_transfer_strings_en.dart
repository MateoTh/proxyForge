// FT-130 L2: the full deck as a ZIP in English (FT-121: export, import,
// conflicts). Kept apart, like its French, so the FT-095 guard lets only
// the deck's files speak of ZIP.

import '../../features/forge/domain/deck_archive/deck_archive.dart';
import '../../features/forge/presentation/cubit/forge_state.dart';
import '../flow_strings.dart';

String _cards(int n) => n == 1 ? '1 card' : '$n cards';

String _designs(int n) => n == 1 ? '1 custom design' : '$n custom designs';

/// Deck export and import texts of [FlowStrings], in English.
mixin DeckTransferStringsEn implements FlowStrings {
  // --- Deck import conflicts ----------------------------------------------

  @override
  String get conflictApplyAll => 'Apply to all';
  @override
  String get conflictCancel => 'Cancel the import';
  @override
  String get conflictConfirm => 'Import the deck';
  @override
  String conflictFooter(int n) =>
      '${n == 1 ? '1 conflict' : '$n conflicts'} · nothing is written before '
      '“Import the deck”.';
  @override
  String get conflictKeepHint =>
      'The imported deck will use your design; the image from the ZIP isn’t '
      'added.';
  @override
  String conflictKeepImpossible(String cardName) =>
      'Not possible: your design is on another card ($cardName).';
  @override
  String get conflictKeepTitle => 'Keep mine';
  @override
  String get conflictMine => 'Mine';

  /// The app shows no other date: ISO order, no month names.
  @override
  String conflictMineDetail(DateTime createdAt) {
    final d = createdAt.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return 'My designs · created ${d.year}-${two(d.month)}-${two(d.day)}';
  }

  @override
  String get conflictNameBracket => 'A design name can’t contain [ or ].';
  @override
  String get conflictNameEmpty => 'Give the design a name.';
  @override
  String conflictNameTaken(String name) =>
      '“$name” already exists in My designs.';
  @override
  String get conflictNewNameLabel => 'New name';
  @override
  String conflictRenameFollows(String name) =>
      'The imported decklist will follow: [perso: $name]';
  @override
  String get conflictRenameHint => 'Both designs stay in My designs.';
  @override
  String get conflictRenameShort => 'Rename';
  @override
  String get conflictRenameTitle => 'Rename the imported design';
  @override
  String conflictReplaceHint(String name) =>
      'Your other decks that use “$name” will show the new image.';
  @override
  String get conflictReplaceShort => 'Replace';
  @override
  String get conflictReplaceTitle => 'Replace mine';
  @override
  String get conflictTextMany =>
      'These designs already exist in My designs, with another image. Yours '
      'on the left, the imported deck’s on the right.';
  @override
  String conflictTextOne(String name) =>
      'The imported deck has a design “$name”, and My designs already has one '
      'with the same name, with another image.';
  @override
  String get conflictTheirs => 'The imported deck’s';
  @override
  String conflictTitleMany(int n) => '$n design names already exist';
  @override
  String get conflictTitleOne => 'This design name already exists';

  // --- Deck export --------------------------------------------------------

  @override
  String designsPersoCount(int n) => _designs(n);
  @override
  String get exportCopyHint => 'To the clipboard, with your artwork choices.';
  @override
  String get exportCopyTitle => 'Copy the decklist';
  @override
  String exportDoneText(DeckExportDone done, {required bool isWeb}) =>
      '${isWeb ? 'Deck downloaded' : 'Deck exported'}: ${done.fileName}'
      ' · ${_cards(done.cards)}'
      '${done.designs > 0 ? ' · ${_designs(done.designs)}' : ''}'
      ' · ${formatBytes(done.bytes)}';
  @override
  String get exportMenuLabel => 'Export';
  @override
  String get exportMenuTooltip =>
      'Copy the decklist, save it as .txt or export the full deck (.zip).';
  @override
  String exportRefusedText(List<String> names) {
    if (names.length == 1) {
      return 'Export not possible. The design “${names.single}” is no longer '
          'in My designs: import its image again or remove it from the card, '
          'then export again.';
    }
    final quoted = [for (final n in names) '“$n”'];
    final list =
        '${quoted.sublist(0, quoted.length - 1).join(', ')} and ${quoted.last}';
    return 'Export not possible. The designs $list are no longer in My '
        'designs: import their images again or remove them from the cards, '
        'then export again.';
  }

  @override
  String get exportRunningLabel => 'Exporting…';
  @override
  String get exportTextHint => 'The text only, without the images.';
  @override
  String exportTextTitle({required bool isWeb}) =>
      isWeb ? 'Download the decklist (.txt)' : 'Save the decklist (.txt)…';
  @override
  String exportZipHint(int designs) => switch (designs) {
    0 => 'The decklist, in a single file to drop into proxyforge.',
    1 =>
      'The decklist and the image of your custom design, in a single file to '
          'drop into proxyforge.',
    _ =>
      'The decklist and the images of your $designs custom designs, in a '
          'single file to drop into proxyforge.',
  };
  @override
  String exportZipTitle({required bool isWeb}) =>
      isWeb ? 'Export the deck (.zip)' : 'Export the deck (.zip)…';

  // --- Deck import --------------------------------------------------------

  @override
  String get importCancelLabel => 'Cancel';
  @override
  String importErrorMessage(DeckImportFailed failed, {required bool isWeb}) {
    final update = isWeb ? 'reload the page to update it' : 'update the app';
    return switch (failed.error) {
      null => 'The designs couldn’t be saved to My designs.',
      DeckArchiveError.notZip ||
      DeckArchiveError.notProxyforge ||
      DeckArchiveError.invalidManifest ||
      DeckArchiveError.missingDesigns =>
        'This file isn’t a proxyforge deck. Drop a .zip exported from '
            'proxyforge, or a .txt decklist.',
      DeckArchiveError.tooRecent =>
        'This deck comes from a newer version of proxyforge: $update, then '
            'drop it again.',
      DeckArchiveError.missingImage ||
      DeckArchiveError.badImage ||
      DeckArchiveError.missingDesign =>
        'The image of the design “${failed.names.firstOrNull ?? ''}”'
            '${failed.back ? ' (back)' : ''} is missing or unreadable in the '
            'ZIP. Ask the deck’s author for a new export.',
      DeckArchiveError.tooLarge ||
      DeckArchiveError.tooManyFiles ||
      DeckArchiveError.unsafePath =>
        'This ZIP is too large or contains unexpected files: it wasn’t '
            'opened. Ask the deck’s author for a new export.',
      DeckArchiveError.unknownGame =>
        'This deck is for a game this version of proxyforge doesn’t know. '
            '${update[0].toUpperCase()}${update.substring(1)}, then drop it '
            'again.',
    };
  }

  @override
  String importErrorTitle(DeckImportFailed failed) => switch (failed.error) {
    null => 'Import not possible',
    DeckArchiveError.notZip ||
    DeckArchiveError.notProxyforge ||
    DeckArchiveError.invalidManifest ||
    DeckArchiveError.missingDesigns => 'File not recognized',
    DeckArchiveError.tooRecent => 'Version too recent',
    DeckArchiveError.missingImage ||
    DeckArchiveError.badImage ||
    DeckArchiveError.missingDesign => 'Missing image',
    DeckArchiveError.tooLarge ||
    DeckArchiveError.tooManyFiles ||
    DeckArchiveError.unsafePath => 'ZIP refused',
    DeckArchiveError.unknownGame => 'Unknown game',
  };
  @override
  String importNoticeText(
    DeckImportNotice notice, {
    String? gameName,
    String? fromName,
  }) {
    final parts = <String>[];
    final added = notice.added;
    final replaced = notice.replaced;
    if (added > 0) parts.add('${_designs(added)} added to My designs');
    if (replaced > 0) {
      parts.add(
        added > 0
            ? '$replaced replaced'
            : '${_designs(replaced)} replaced in My designs',
      );
    }
    final detail = parts.join(', ');
    if (gameName != null && fromName != null) {
      return 'Deck imported. Game: $gameName (you were on $fromName).'
          '${detail.isEmpty ? '' : ' $detail.'}';
    }
    return detail.isEmpty ? 'Deck imported.' : 'Deck imported: $detail.';
  }

  @override
  String get importReadingDetail => 'Checking the images';
  @override
  String importReadingTitle(String fileName) => 'Reading $fileName…';
  @override
  String get nothingChanged => 'Nothing was changed.';
  @override
  String removeDesignsLabel(int n) =>
      n == 1 ? 'Remove the design' : 'Remove the designs';
  @override
  String get seeDesignsLabel => 'See My designs';
}
