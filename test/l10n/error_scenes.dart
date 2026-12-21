/// FT-130 L4 : erreurs bloquantes (source injoignable, aucune carte
/// reconnue, écriture impossible), decklist illisible à l'accueil et
/// avertissements de Terminé, repris des outils de captures FT-092, FT-097,
/// FT-107 et FT-108.
library;

import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/decklist_parse_result.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';

import '../support/forge_fakes.dart';
import 'flow_scenes.dart';
import 'screen_harness.dart';

const _deck =
    '1 Kambal, Profiteering Mayor (OTJ) 211\n'
    '4 Lightning Bolt (2ED) 162';

const _base = ForgeState(
  settings: ForgeSettings(
    outputDir: '/out',
    model: 'upscayl-standard-4x',
    print: PrintSettings(paper: PaperSize.a4, backPreset: BackPreset.classic),
  ),
  engine: readyEngine,
  cache: sampleCache,
  input: PastedDecklist(_deck),
);

ForgeState _failed(ForgeFailure failure, {ForgeState base = _base}) =>
    base.copyWith(phase: ForgePhase.failed, failure: failure);

final ForgeState unreachable = _failed(
  const SourceUnreachable(attempts: 3, timeoutSeconds: 30),
);

final ForgeState unreachablePokemon = _failed(
  const SourceUnreachable(
    attempts: 3,
    timeoutSeconds: 30,
    source: 'TCGdex',
    host: 'api.tcgdex.net',
  ),
);

final ForgeState noCard = _failed(
  const NoCardRecognized(lineCount: 3),
  base: _base.copyWith(
    input: const PastedDecklist(
      'https://moxfield.com/decks/kambal-aristocrates',
    ),
  ),
);

final ForgeState writeFailed = _failed(
  const OutputWriteFailed(
    path: '/out/deck.pdf',
    reason: 'No space left on device (errno = 28)',
  ),
);

/// X1 : du texte, mais aucune carte (avis sous le champ).
final ForgeState unreadable = _base.copyWith(
  input: const PastedDecklist('https://moxfield.com/decks/kambal-aristocrates'),
);

/// Terminé avec tous les avertissements : ligne illisible, carte
/// introuvable, upscale [reason], dernière feuille incomplète.
ForgeState warned(UpscaleSkipReason reason) => done.copyWith(
  warnings: ForgeWarnings(
    unrecognized: const [
      UnrecognizedLine(lineNumber: 20, raw: 'SB: 1 Deadly Dispute'),
    ],
    notFound: const [
      NotFoundCard(
        name: 'Slaughter Specialist',
        setCode: 'pmid',
        number: '122p',
      ),
    ],
    upscaleSkipped: reason,
    sheetFill: const SheetFill(
      cards: 22,
      perSheet: 9,
      sheets: 3,
      free: 5,
      paper: 'A4',
    ),
  ),
);

/// Moteur absent à l'accueil desktop.
final ForgeState noEngine = _base.copyWith(engine: const EngineUnavailable());

/// Les scènes de L4.
List<Scene> l4Scenes() => [
  for (final (name, page, size) in [
    ('desktop', desktopPage, desktop),
    ('web', webPage, web),
  ]) ...[
    Scene('$name unreachable', size: size, state: unreachable, page: page),
    Scene(
      '$name unreachable, Pokémon',
      size: size,
      state: unreachablePokemon,
      page: page,
      game: GameId.pokemon,
    ),
    Scene('$name no card', size: size, state: noCard, page: page),
    Scene(
      '$name no card, Pokémon',
      size: size,
      state: noCard,
      page: page,
      game: GameId.pokemon,
    ),
    Scene('$name write failed', size: size, state: writeFailed, page: page),
    Scene(
      '$name unreadable decklist',
      size: size,
      state: unreadable,
      page: page,
    ),
    for (final reason in UpscaleSkipReason.values)
      Scene(
        '$name done, warnings, ${reason.name}',
        size: size,
        state: warned(reason),
        page: page,
      ),
  ],
  Scene('desktop no engine', size: desktop, state: noEngine, page: desktopPage),
  for (final size in phones)
    for (final (name, page) in [
      ('phone', phonePage),
      ('narrow web', narrowPage),
    ]) ...[
      for (final (label, state, game) in [
        ('unreachable', unreachable, GameId.magic),
        ('no card', noCard, GameId.magic),
        ('no card, Lorcana', noCard, GameId.lorcana),
        ('write failed', writeFailed, GameId.magic),
        ('unreadable decklist', unreadable, GameId.magic),
        ('done, warnings', warned(UpscaleSkipReason.failed), GameId.magic),
      ])
        Scene(
          '$name $label ${size.width.toInt()}',
          size: size,
          state: state,
          page: page,
          game: game,
          phonePadding: name == 'phone',
        ),
    ],
];
