/// FT-130 L3 : Réglages (trois onglets desktop, Ce navigateur sur le web,
/// téléphone et web étroit, feuilles de choix), bandeau de mise à jour et
/// impression thermique des jetons, repris des outils de captures FT-100,
/// FT-103, FT-104 et FT-115.
library;

import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/presentation/widgets/settings_groups.dart';
import 'package:proxyforge/features/forge/domain/color_correction.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/render_sample.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/token_print/domain/models/mono_bitmap.dart';
import 'package:proxyforge/features/token_print/domain/models/print_event.dart';
import 'package:proxyforge/features/token_print/domain/models/token_art.dart';
import 'package:proxyforge/features/token_print/domain/models/token_print_prefs.dart';
import 'package:proxyforge/features/token_print/domain/ports/printer_link.dart';
import 'package:proxyforge/features/token_print/presentation/cubit/token_print_cubit.dart';
import 'package:proxyforge/features/token_print/presentation/cubit/token_print_state.dart';
import 'package:proxyforge/features/token_print/presentation/mobile/token_print_page.dart';
import 'package:proxyforge/features/update/domain/app_version.dart';
import 'package:proxyforge/features/update/presentation/update_cubit.dart';
import 'package:proxyforge/features/update/presentation/update_state.dart';
import 'package:proxyforge/features/update/update_root.dart';

import '../support/forge_fakes.dart';
import '../support/images.dart';
import 'flow_scenes.dart';
import 'screen_harness.dart';

class _MockTokens extends MockCubit<TokenPrintState>
    implements TokenPrintCubit {}

class _MockUpdate extends MockCubit<UpdateState> implements UpdateCubit {}

// --- Réglages ---------------------------------------------------------------

final _sample = RenderSample(
  key: const CardKey('otj-211'),
  name: 'Kambal, Profiteering Mayor',
  code: 'OTJ 211',
  thumbnailUrl: Uri.parse('https://c/normal/otj_211.jpg'),
  front: CardFace(
    side: FaceSide.front,
    imageUrl: Uri.parse('https://c/png/otj_211.png'),
  ),
);

const _settingsBase = ForgeState(
  settings: ForgeSettings(
    outputDir: '~/Documents/proxyforge',
    model: 'realesrgan-x4plus',
    print: PrintSettings(
      paper: PaperSize.a4,
      bleed: Bleed.mm1,
      duplex: Duplex.longEdge,
      backPreset: BackPreset.classic,
      backImagePath: '/cache/backs/classic.jpg',
    ),
  ),
  engine: readyEngine,
  cache: sampleCache,
  settingsOpen: true,
  input: PastedDecklist('1 Kambal, Profiteering Mayor (OTJ) 211'),
);

ForgeState _settings({
  PrintSettings Function(PrintSettings)? print,
  CardLanguage language = CardLanguage.en,
  bool skipUpscale = false,
  int illustration = 100,
  RenderSampleState? sample,
  EngineStatus engine = readyEngine,
  CalibrationStatus? calibration,
  ColorSheetStatus? colorSheet,
}) => _settingsBase.copyWith(
  engine: engine,
  renderSample: sample ?? RenderSampleReady(_sample),
  calibration: calibration,
  colorSheet: colorSheet,
  settings: _settingsBase.settings.copyWith(
    preferredLanguage: language,
    skipUpscale: skipUpscale,
    illustrationUpscale: illustration,
    print: (print ?? (p) => p)(_settingsBase.settings.print),
  ),
);

final ForgeState settingsGuillotine = _settings();
final ForgeState settingsSilhouette = _settings(
  print: (p) => p.copyWith(
    cutLayout: CutLayout.silhouette,
    cutMarks: CutMarks.none,
    duplex: Duplex.shortEdge,
  ),
  language: CardLanguage.fr,
  calibration: const CalibrationRunning(),
);
final ForgeState settingsPress = _settings(
  print: (p) => p.copyWith(
    cutLayout: CutLayout.press,
    cardMarks: CardMarks.rounded,
    duplex: Duplex.off,
    backPreset: null,
    backImagePath: null,
  ),
  calibration: const CalibrationReady('/out/proxyforge-calibrage.pdf'),
);
final ForgeState settingsCustomBack = _settings(
  print: (p) => p.copyWith(backPreset: null, backImagePath: '/home/me/dos.png'),
  calibration: const CalibrationFailed('disk full'),
);
final ForgeState settingsRender = _settings(
  illustration: 40,
  colorSheet: const ColorSheetRunning(upscaling: true),
);
final ForgeState settingsRenderCustom = _settings(
  print: (p) => p.copyWith(
    colorPreset: ColorPreset.custom,
    customMidtones: 15,
    customVibrance: 25,
  ),
  colorSheet: const ColorSheetReady('/out/proxyforge-planche-couleur.pdf'),
);
final ForgeState settingsRenderOff = _settings(
  skipUpscale: true,
  print: (p) => p.copyWith(colorPreset: ColorPreset.bright),
  colorSheet: const ColorSheetFailed('disk full'),
);
final ForgeState settingsRenderFailed = _settings(
  sample: const RenderSampleFailed('api.scryfall.com'),
  colorSheet: const ColorSheetRunning(),
);
final ForgeState settingsNoDeck = _settings(sample: const RenderSampleNone())
    .copyWith(input: const PastedDecklist(''));
final ForgeState settingsNoEngine = _settings(
  engine: const EngineUnavailable(),
);

final ForgeState settingsPhone = _settings().copyWith(
  settings: _settings().settings.copyWith(
    outputDir: '/data/user/0/app/Documents/proxyforge',
  ),
);

// --- Mise à jour ------------------------------------------------------------

const _home = ForgeState(
  settings: ForgeSettings(outputDir: '/out', model: 'upscayl-standard-4x'),
  engine: readyEngine,
  cache: sampleCache,
);

Widget updatePage([
  UpdateState state = const UpdateAvailable(AppVersion(0, 2, 0)),
]) {
  final update = _MockUpdate();
  whenListen(update, const Stream<UpdateState>.empty(), initialState: state);
  when(update.start).thenAnswer((_) async {});
  return updateHome(
    child: const ForgePage(thumbnailImage: fakeThumbnail),
    enabled: true,
    create: () => update,
  );
}

// --- Jetons thermiques ------------------------------------------------------

final Uint8List _png = kTransparentImage;

TokenArt _art(String name, String set, String number) => TokenArt(
  name: name,
  typeLine: 'Token Creature — Soldier',
  set: set,
  number: number,
  artCropUrl: Uri.parse('https://c/art/${set}_$number.jpg'),
);

final _arts = [
  _art('Treasure', 'tafr', '15'),
  _art('Soldier', 'tmkc', '3'),
  _art('Food', 'tmid', '3'),
];

final _series = [
  for (var i = 0; i < _arts.length; i++)
    SeriesItem(
      art: _arts[i],
      quantity: 3 - i,
      bitmap: MonoBitmap(384, 536),
      png: _png,
    ),
];

final _tickets = [
  for (final item in _series)
    for (var copy = 1; copy <= item.quantity; copy++)
      PrintTicket(
        art: item.art,
        bitmap: item.bitmap,
        png: item.png,
        copy: copy,
        copies: item.quantity,
      ),
];

const _empty = TokenPrintState(prefsLoaded: true);

final _connected = TokenPrintState(
  prefs: const TokenPrintPrefs(
    printer: SavedPrinter(id: 'a', name: 'GB03'),
  ),
  prefsLoaded: true,
  series: _series,
  linkStatus: PrinterLinkStatus.connected,
  linkedName: 'GB03',
);

PrintRunState _run(
  PrintRunStatus status, {
  PrinterFailureReason? reason,
  int current = 4,
}) => PrintRunState(
  tickets: _tickets,
  status: status,
  printerName: 'GB03',
  current: current,
  fraction: current / _tickets.length,
  reason: reason,
);

const _devices = [
  PrinterDevice(id: 'a', name: 'GB03'),
  PrinterDevice(id: 'b', name: 'MX06'),
  PrinterDevice(id: 'e', name: 'Pixel Buds'),
];

/// États de l'écran des jetons (nom, état).
final List<(String, TokenPrintState)> tokenStates = [
  ('tokens empty', _empty),
  (
    'tokens searching',
    _empty.copyWith(query: 'soldier', searchStatus: TokenSearchStatus.loading),
  ),
  (
    'tokens results',
    _connected.copyWith(
      query: 'soldier',
      searchStatus: TokenSearchStatus.done,
      results: _arts,
    ),
  ),
  (
    'tokens no result',
    _empty.copyWith(query: 'zzz', searchStatus: TokenSearchStatus.done),
  ),
  (
    'tokens search failed',
    _empty.copyWith(query: 'soldier', searchStatus: TokenSearchStatus.failed),
  ),
  ('tokens series', _connected),
  (
    'tokens series, no printer',
    _connected.copyWith(
      prefs: const TokenPrintPrefs(),
      linkStatus: PrinterLinkStatus.none,
      linkedName: () => null,
    ),
  ),
  (
    'tokens preview',
    _connected.copyWith(
      preview: () => TicketPreview(
        art: _arts.first,
        status: TicketPreviewStatus.ready,
        bitmap: MonoBitmap(384, 536),
        png: _png,
      ),
    ),
  ),
  (
    'tokens preview failed',
    _connected.copyWith(
      preview: () =>
          TicketPreview(art: _arts.first, status: TicketPreviewStatus.failed),
    ),
  ),
  for (final status in PickerStatus.values)
    (
      'tokens picker ${status.name}',
      _connected.copyWith(
        picker: () => PrinterPickerState(
          status: status,
          devices:
              status == PickerStatus.done || status == PickerStatus.scanning
              ? _devices
              : const [],
          othersOpen: true,
        ),
      ),
    ),
  ('tokens strip', _connected.copyWith(stripOpen: true, stripPng: () => _png)),
  ('tokens print settings', _connected.copyWith(printSettingsOpen: true)),
  (
    'tokens print running',
    _connected.copyWith(print: () => _run(PrintRunStatus.running)),
  ),
  (
    'tokens print paused',
    _connected.copyWith(print: () => _run(PrintRunStatus.paused)),
  ),
  (
    'tokens print done',
    _connected.copyWith(
      print: () => _run(PrintRunStatus.done, current: _tickets.length),
    ),
  ),
  for (final reason in PrinterFailureReason.values)
    (
      'tokens print failed ${reason.name}',
      _connected.copyWith(
        print: () => _run(PrintRunStatus.failed, reason: reason),
      ),
    ),
];

Widget Function(Widget) _withTokens(TokenPrintState state) => (child) {
  final cubit = _MockTokens();
  whenListen(cubit, const Stream<TokenPrintState>.empty(), initialState: state);
  return BlocProvider<TokenPrintCubit>.value(value: cubit, child: child);
};

Widget _tokenPage() =>
    TokenPrintPage(thumbnailImage: fakeThumbnail, onHome: () {});

// --- Pages et gestes --------------------------------------------------------

Widget _desktopPage() => const ForgePage(thumbnailImage: fakeThumbnail);
Widget _webPage() => ForgePage(
  thumbnailImage: fakeThumbnail,
  isWeb: true,
  onWindowsDownload: () {},
);
Widget _phonePage() =>
    MobileForgePage(thumbnailImage: fakeThumbnail, onHome: () {});
Widget _narrowPage() =>
    MobileForgePage(thumbnailImage: fakeThumbnail, isWeb: true, onHome: () {});

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

/// FT-132 : ouvre un groupe du tiroir Réglages (grand écran).
Future<void> Function(WidgetTester) _group(SettingsGroup group) =>
    (tester) async {
      await tester.tap(find.byKey(ForgeKeys.settingsGroup(group)));
      await _settle(tester);
    };

Future<void> Function(WidgetTester) _row(Key key) => (tester) async {
  await tester.scrollUntilVisible(
    find.byKey(key),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(find.byKey(key));
  await _settle(tester);
};

/// FT-132 R3 : déplie le détail des traits aux cartes et le fait voir.
Future<void> _cardMarkDetail(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(ForgeKeys.cardMarkDetail));
  await tester.pump();
  await tester.tap(find.byKey(ForgeKeys.cardMarkDetail));
  await _settle(tester);
  await tester.ensureVisible(find.byKey(ForgeKeys.cardMarkWidthPlus));
  await _settle(tester);
}

Future<void> _bottom(WidgetTester tester) async {
  await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
  await _settle(tester);
}

const _desktop = Size(1280, 720);
const _web = Size(1280, 800);
const _phones = [Size(390, 844), Size(360, 780)];

/// Les scènes de L3.
List<Scene> l3Scenes() => [
  // Desktop (FT-132) : chaque groupe du tiroir.
  for (final (name, state) in [
    ('guillotine', settingsGuillotine),
    ('silhouette', settingsSilhouette),
    ('press', settingsPress),
  ])
    Scene(
      'desktop settings print $name',
      size: _desktop,
      state: state,
      page: _desktopPage,
    ),
  Scene(
    'desktop settings print card mark detail',
    size: _desktop,
    state: settingsGuillotine,
    page: _desktopPage,
    after: _cardMarkDetail,
  ),
  for (final (name, state) in [
    ('long edge', settingsGuillotine),
    ('silhouette', settingsSilhouette),
    ('custom back', settingsCustomBack),
  ])
    Scene(
      'desktop settings duplex $name',
      size: _desktop,
      state: state,
      page: _desktopPage,
      after: _group(SettingsGroup.duplex),
    ),
  for (final (name, state) in [
    ('ready', settingsRender),
    ('upscale off', settingsRenderOff),
  ])
    Scene(
      'desktop settings cards $name',
      size: _desktop,
      state: state,
      page: _desktopPage,
      after: _group(SettingsGroup.cards),
    ),
  for (final (name, state) in [
    ('ready', settingsRender),
    ('custom', settingsRenderCustom),
    ('sample failed', settingsRenderFailed),
    ('no deck', settingsNoDeck),
  ])
    Scene(
      'desktop settings color $name',
      size: _desktop,
      state: state,
      page: _desktopPage,
      after: _group(SettingsGroup.color),
    ),
  for (final (name, state) in [
    ('ready', settingsGuillotine),
    ('no engine', settingsNoEngine),
  ])
    Scene(
      'desktop settings files $name',
      size: _desktop,
      state: state,
      page: _desktopPage,
      after: _group(SettingsGroup.files),
    ),
  Scene(
    'desktop settings about',
    size: _desktop,
    state: settingsGuillotine,
    page: _desktopPage,
    after: _group(SettingsGroup.about),
  ),
  // Web large : Impression, Recto-verso, Cartes, Couleur, Ce navigateur.
  Scene(
    'web settings print',
    size: _web,
    state: settingsGuillotine,
    page: _webPage,
  ),
  for (final (name, group) in [
    ('duplex', SettingsGroup.duplex),
    ('cards', SettingsGroup.cards),
    ('color', SettingsGroup.color),
    ('browser', SettingsGroup.files),
  ])
    Scene(
      'web settings $name',
      size: _web,
      state: name == 'color' ? settingsRender : settingsGuillotine,
      page: _webPage,
      after: _group(group),
    ),
  // Mise à jour (Windows).
  Scene(
    'desktop update banner',
    size: _desktop,
    state: _home,
    page: updatePage,
  ),
  // FT-135 : états E1 à E6 du bandeau.
  for (final (label, state, forge) in <(String, UpdateState, ForgeState)>[
    (
      'update',
      const UpdateAvailable(AppVersion(0, 2, 0), automatic: true),
      _home,
    ),
    ('downloading', const UpdateDownloading(AppVersion(0, 2, 0), 42), _home),
    ('ready', const UpdateReady(AppVersion(0, 2, 0)), _home),
    (
      'ready during forge',
      const UpdateReady(AppVersion(0, 2, 0)),
      runningDownload,
    ),
    ('ready in preview', const UpdateReady(AppVersion(0, 2, 0)), previewGrid),
    ('failed', const UpdateFailed(AppVersion(0, 2, 0)), _home),
    (
      'failed at launch',
      const UpdateFailed(AppVersion(0, 2, 0), atLaunch: true),
      _home,
    ),
    ('done', const UpdateDone(AppVersion(0, 2, 0)), _home),
  ])
    Scene(
      'desktop update $label',
      size: _desktop,
      state: forge,
      page: () => updatePage(state),
    ),
  // Téléphone et web étroit : liste, bas de liste, feuilles.
  for (final size in _phones)
    for (final (name, page) in [
      ('phone', _phonePage),
      ('narrow web', _narrowPage),
    ]) ...[
      for (final (label, state) in [
        ('', settingsPhone),
        (' silhouette', settingsSilhouette),
        (' press', settingsPress),
        (' custom back', settingsCustomBack),
      ])
        Scene(
          '$name ${size.width.toInt()} settings$label',
          size: size,
          state: state,
          page: page,
          phonePadding: name == 'phone',
        ),
      Scene(
        '$name ${size.width.toInt()} settings bottom',
        size: size,
        state: settingsPhone,
        page: page,
        phonePadding: name == 'phone',
        after: _bottom,
      ),
      // FT-132 (R2) : le détail de chaque groupe, en second écran.
      for (final group in SettingsGroup.values)
        Scene(
          '$name ${size.width.toInt()} settings detail ${group.name}',
          size: size,
          state: settingsPhone,
          page: page,
          phonePadding: name == 'phone',
          after: _row(ForgeKeys.settingsGroup(group)),
        ),
      Scene(
        '$name ${size.width.toInt()} settings detail card mark detail',
        size: size,
        state: settingsPhone,
        page: page,
        phonePadding: name == 'phone',
        after: (tester) async {
          await _row(ForgeKeys.settingsGroup(SettingsGroup.print))(tester);
          await _cardMarkDetail(tester);
        },
      ),
      for (final (label, state, group) in [
        ('silhouette', settingsSilhouette, SettingsGroup.print),
        ('custom back', settingsCustomBack, SettingsGroup.duplex),
      ])
        Scene(
          '$name ${size.width.toInt()} settings detail $label',
          size: size,
          state: state,
          page: page,
          phonePadding: name == 'phone',
          after: _row(ForgeKeys.settingsGroup(group)),
        ),
    ],
  // Jetons thermiques (téléphone).
  for (final size in _phones)
    for (final (name, state) in tokenStates)
      Scene(
        'phone ${size.width.toInt()} $name',
        size: size,
        state: _home,
        page: _tokenPage,
        phonePadding: true,
        wrap: _withTokens(state),
      ),
];
