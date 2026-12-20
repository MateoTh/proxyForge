import '../../../../l10n/app_strings_fr.dart';
import '../../../../l10n/app_strings.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../motion/running_motion.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_radius.dart';
import '../theme/forge_text.dart';
import 'card_tile.dart' show ThumbnailImage;
import 'forge_buttons.dart';
import 'card_format_scope.dart';
import 'game_scope.dart';

/// Le compteur géant : un nombre et son unité.
typedef RunCounter = ({String value, String unit});

/// Compteur de l'étape active (FT-096) : les images dès qu'elles sont
/// comptées, sinon les cartes de la decklist lue, sinon rien.
///
/// [strings] : la langue de l'unité.
RunCounter? runCounter(
  ForgeState state, {
  AppStrings strings = const AppStringsFr(),
}) {
  final run = state.run;
  final done = run.done;
  final total = run.total;
  if (done != null && total != null) {
    return (value: '$done / $total', unit: strings.counterImages);
  }
  final summary = state.summary;
  if (summary == null) return null;
  return (value: '${summary.cardCount}', unit: strings.counterCards);
}

/// Détail d'une étape sur l'écran En cours desktop : le compteur est dans le
/// héros, la ligne ne garde que ce qu'il ne dit pas.
///
/// [strings] : la langue du détail.
String runStepDetail(
  StepProgress step,
  ForgeState state, {
  AppStrings strings = const AppStringsFr(),
}) {
  final run = state.run;
  switch (step.step) {
    case ForgeStep.parse:
      return step.detail;
    case ForgeStep.resolve:
      final found = run.found;
      return step.status == StepStatus.done && found != null
          ? strings.resolvedDetail(found, state.warnings.notFound.length)
          : step.detail;
    case ForgeStep.download:
      return switch (step.status) {
        StepStatus.active =>
          run.cacheHits > 0 ? strings.cacheHitsDetail(run.cacheHits) : '',
        StepStatus.done => strings.downloadDoneDetail(run.imageCount),
        _ => '',
      };
    case ForgeStep.upscale:
      final off =
          step.status == StepStatus.skipped ||
          (step.status == StepStatus.todo && state.settings.skipUpscale);
      return off
          ? ''
          : strings.upscaleRunDetail(
              state.settings.scale,
              blendPercent: run.blendPercent,
            );
    case ForgeStep.pdf:
      return '';
  }
}

/// L'étape active, `null` entre deux étapes (FT-128, P2 : la barre ne glisse
/// pas d'une étape à l'autre).
ForgeStep? runActiveStep(ForgeState state) {
  for (final step in state.steps) {
    if (step.status == StepStatus.active) return step.step;
  }
  return null;
}

/// Rendu d'une vignette de la grille.
enum RunTileLook {
  /// À télécharger : vide, en tireté.
  pending,

  /// En cours de téléchargement : nom de la carte, contour orange.
  current,

  /// L'image, nette.
  image,

  /// L'image, atténuée : pas encore upscalée.
  dimmed,
}

class RunTile {
  const RunTile({required this.name, required this.path, required this.look});

  final String name;
  final String? path;
  final RunTileLook look;
}

/// Les vignettes de la grille. Le contour orange ne marque que l'image en
/// cours de **téléchargement** : pendant l'upscale, le moteur ne dit pas
/// laquelle il traite (décision de Matéo, 2026-12-09).
List<RunTile> runTiles(ForgeState state) {
  StepStatus status(ForgeStep step) => state.steps
      .firstWhere(
        (p) => p.step == step,
        orElse: () => StepProgress(step: step, status: StepStatus.todo),
      )
      .status;
  final upscaling = status(ForgeStep.upscale) == StepStatus.active;
  var currentSet = false;
  return [
    for (final image in state.run.images)
      RunTile(
        name: image.name,
        path: image.path,
        look: () {
          if (image.path == null) {
            if (currentSet) return RunTileLook.pending;
            currentSet = true;
            return RunTileLook.current;
          }
          return upscaling && !image.ready
              ? RunTileLook.dimmed
              : RunTileLook.image;
        }(),
      ),
  ];
}

/// Colonnes et largeur de vignette d'une grille de [count] images qui tient
/// dans [box] sans défiler : au moins 5 colonnes, les vignettes les plus
/// larges possible ; à largeur égale, le moins de colonnes. [ratio] :
/// largeur sur hauteur d'une carte du jeu (EN-006).
({int columns, double tileWidth}) fitRunGrid(
  int count,
  Size box, {
  double ratio = 63 / 88,
}) {
  final n = math.max(count, 1);
  var best = (columns: RunningView.minColumns, tileWidth: 0.0);
  for (
    var columns = RunningView.minColumns;
    columns <= n || columns == RunningView.minColumns;
    columns++
  ) {
    final rows = (n / columns).ceil();
    final byWidth = (box.width - RunningView.gapX * (columns - 1)) / columns;
    // Plus de colonnes ne feront pas mieux que la meilleure largeur.
    if (byWidth <= best.tileWidth) break;
    final byHeight =
        (box.height - RunningView.gapY * (rows - 1)) / rows * ratio;
    final width = math.min(byWidth, byHeight);
    if (width > best.tileWidth + 1e-9) {
      best = (columns: columns, tileWidth: width);
    }
  }
  return (columns: best.columns, tileWidth: math.max(0, best.tileWidth));
}

/// L'écran En cours desktop (FT-096, `refs/maquette`, page 2 : E3, E4) : à
/// gauche (420) le compteur de l'étape active, sa barre, les cinq étapes et
/// « Annuler » ; à droite la grille des images du deck.
class RunningView extends StatelessWidget {
  const RunningView({
    super.key,
    required this.state,
    required this.thumbnailImage,
    required this.onCancel,
    this.isWeb = false,
  });

  final ForgeState state;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onCancel;

  /// FT-106 (W5) : sans ligne de fichier, étapes numérotées par position,
  /// détail du téléchargement en images, note de l'onglet ; marges 16 / 20
  /// / 28 (la colonne de 1000 est posée par `ForgePage`).
  final bool isWeb;

  /// FT-109 : temps restant de l'étape en cours (desktop seul).
  String? _eta(StepProgress step, AppStrings strings) {
    final eta = step.eta;
    if (isWeb || eta == null || step.status != StepStatus.active) return null;
    return strings.remainingLabel(eta.remaining);
  }

  /// Détail d'une étape ; sur le web, le téléchargement en cours se compte.
  String _detail(StepProgress step, AppStrings strings) {
    final run = state.run;
    if (isWeb &&
        step.step == ForgeStep.download &&
        step.status == StepStatus.active &&
        run.done != null &&
        run.total != null) {
      return '${run.done} / ${run.total} ${strings.counterImages}';
    }
    return runStepDetail(step, state, strings: strings);
  }

  static const double leftWidth = 420;
  static const double columnGap = 36;

  /// Sous cette largeur, la colonne droite n'a plus de place pour la grille.
  static const double minGridWidth = 200;

  static const int minColumns = 5;
  static const double gapX = 10;
  static const double gapY = 12;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final counter = runCounter(state, strings: AppStrings.of(context));

    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!isWeb) ...[
          Row(
            spacing: 8,
            children: [
              Icon(ForgeIcons.fileText, size: 16, color: c.fg3),
              Flexible(
                child: Text(
                  AppStrings.of(context).inputDisplayName(state.input),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
        ],
        // Jamais coupé ni replié (charte, règle 7) : faute de place, le
        // groupe rétrécit.
        SizedBox(
          height: ForgeSize.hero * 0.92,
          child: counter == null
              ? null
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.bottomLeft,
                  child: Row(
                    key: ForgeKeys.runCounter,
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    spacing: 10,
                    children: [
                      Text(
                        counter.value,
                        softWrap: false,
                        style: ForgeText.display(ForgeSize.hero, color: c.fg1),
                      ),
                      Text(
                        counter.unit,
                        softWrap: false,
                        style: ForgeText.display(
                          ForgeSize.screen,
                          color: c.fg1,
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        const SizedBox(height: 12),
        // Couleurs (`pr` sur `sf2`) et angles droits : thème de progression.
        // FT-128 (MA5, P2) : la barre glisse au sein d'une étape.
        RunProgressBar(
          barKey: ForgeKeys.runBar,
          fraction: state.run.fraction,
          step: runActiveStep(state),
        ),
        const SizedBox(height: 18),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: c.bd)),
          ),
          child: Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Column(
              children: [
                for (final (i, step) in state.steps.indexed)
                  RunStepRow(
                    step: step,
                    detail: _detail(step, AppStrings.of(context)),
                    number: isWeb ? i + 1 : null,
                    eta: _eta(step, AppStrings.of(context)),
                  ),
              ],
            ),
          ),
        ),
        if (isWeb) ...[
          const SizedBox(height: 18),
          Text(
            AppStrings.of(context).webRunNote,
            key: ForgeKeys.webRunNote,
            style: ForgeText.ui(ForgeSize.body, color: c.fg3),
          ),
        ],
        const Spacer(),
        const SizedBox(height: 18),
        Align(
          alignment: Alignment.centerLeft,
          child: ForgeSecondaryButton.flat(
            key: ForgeKeys.cancelButton,
            label: AppStrings.of(context).cancelLabel,
            onPressed: onCancel,
          ),
        ),
      ],
    );

    // La colonne remplit la hauteur ; trop basse, elle défile.
    final leftColumn = KeyedSubtree(
      key: ForgeKeys.runLeft,
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: IntrinsicHeight(child: left),
          ),
        ),
      ),
    );

    return Padding(
      // FT-106, FT-107 : les marges du cadre web, sur desktop aussi.
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: LayoutBuilder(
        builder: (context, box) {
          final showGrid = box.maxWidth - leftWidth - columnGap >= minGridWidth;
          if (!showGrid) return leftColumn;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: leftWidth, child: leftColumn),
              const SizedBox(width: columnGap),
              Expanded(
                child: _Grid(
                  tiles: runTiles(state),
                  thumbnailImage: thumbnailImage,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Une étape : icône, numéro, titre, détail. Une ligne de 38 sous un filet.
class RunStepRow extends StatelessWidget {
  const RunStepRow({
    super.key,
    required this.step,
    required this.detail,
    this.number,
    this.eta,
  });

  final StepProgress step;
  final String detail;

  /// FT-109 : temps restant, après le détail, jamais coupé.
  final String? eta;

  /// Rang affiché ; `null` : celui de l'étape (mobile : sans l'upscale).
  final int? number;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final active = step.status == StepStatus.active;
    // L'étape en cours seule porte l'orange (`prt`).
    final Widget icon = switch (step.status) {
      StepStatus.done => Icon(ForgeIcons.checkCircle, size: 16, color: c.ok),
      StepStatus.skipped => Icon(ForgeIcons.minus, size: 16, color: c.fg3),
      StepStatus.active => SpinningLoader(size: 16, color: c.prt),
      StepStatus.todo => Icon(ForgeIcons.circle, size: 16, color: c.bd),
    };
    final titleColor = switch (step.status) {
      StepStatus.active => c.prt,
      StepStatus.done => c.fg1,
      StepStatus.todo || StepStatus.skipped => c.fg3,
    };
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.bd)),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 1),
        child: SizedBox(
          key: ForgeKeys.runStep(step.step),
          height: 38,
          child: Row(
            spacing: 8,
            children: [
              SizedBox(
                width: 18,
                child: Align(alignment: Alignment.centerLeft, child: icon),
              ),
              SizedBox(
                width: 26,
                child: Text(
                  (number ?? step.number).toString().padLeft(2, '0'),
                  style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
                ),
              ),
              // Titre et détail se partagent la place ; le détail se coupe
              // au lieu de déborder (FT-101 : « 64 cartes uniques, lot 1/1 »
              // sur un téléphone).
              Expanded(
                child: Text(
                  AppStrings.of(context)
                      .stepTitle(step.step, copy: GameScope.copyOf(context)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(
                    ForgeSize.body,
                    color: titleColor,
                    weight: active ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ),
              if (detail.isNotEmpty)
                Flexible(
                  child: Text(
                    detail,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
                  ),
                ),
              if (eta case final eta?)
                Text(
                  detail.isEmpty ? eta : '· $eta',
                  key: ForgeKeys.stepEta,
                  maxLines: 1,
                  softWrap: false,
                  style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// La grille, centrée en hauteur, ajustée à sa colonne par [fitRunGrid].
class _Grid extends StatelessWidget {
  const _Grid({required this.tiles, required this.thumbnailImage});

  final List<RunTile> tiles;
  final ThumbnailImage thumbnailImage;

  @override
  Widget build(BuildContext context) {
    if (tiles.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, box) {
        final fit = fitRunGrid(
          tiles.length,
          box.biggest,
          ratio: CardFormatScope.of(context).aspectRatio,
        );
        final width = fit.tileWidth;
        final height = width / CardFormatScope.of(context).aspectRatio;
        return Align(
          alignment: Alignment.centerLeft,
          child: Column(
            key: ForgeKeys.runGrid,
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: RunningView.gapY,
            children: [
              for (var i = 0; i < tiles.length; i += fit.columns)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: RunningView.gapX,
                  children: [
                    for (
                      var j = i;
                      j < math.min(i + fit.columns, tiles.length);
                      j++
                    )
                      SizedBox(
                        width: width,
                        height: height,
                        // FT-128 (MA5) : apparition quand l'image arrive.
                        child: RunTileMotion(
                          index: j,
                          look: tiles[j].look,
                          child: RunTileView(
                            tile: tiles[j],
                            thumbnailImage: thumbnailImage,
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Une vignette de la grille (63 : 88, angles de 4).
class RunTileView extends StatelessWidget {
  const RunTileView({
    super.key,
    required this.tile,
    required this.thumbnailImage,
  });

  final RunTile tile;
  final ThumbnailImage thumbnailImage;

  /// Sous cette largeur, le nom de la carte en cours n'est plus lisible.
  static const double minNameWidth = 56;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final radius = BorderRadius.circular(ForgeRadius.card);
    final path = tile.path;
    switch (tile.look) {
      case RunTileLook.pending:
        return CustomPaint(
          painter: _DashedBorder(color: c.bd, radius: ForgeRadius.card),
        );
      case RunTileLook.current:
        return CustomPaint(
          // Contour `pr` de 2, décalé de 2 vers l'extérieur.
          foregroundPainter: _Outline(color: c.pr, radius: ForgeRadius.card),
          child: DecoratedBox(
            decoration: BoxDecoration(color: c.sf2, borderRadius: radius),
            child: LayoutBuilder(
              builder: (context, box) => box.maxWidth < minNameWidth
                  ? const SizedBox.expand()
                  : Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          tile.name,
                          textAlign: TextAlign.center,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          style: ForgeText.mono(
                            ForgeSize.caption,
                            color: c.fg3,
                            height: 1.25,
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        );
      case RunTileLook.image || RunTileLook.dimmed:
        return Opacity(
          opacity: tile.look == RunTileLook.dimmed ? 0.38 : 1,
          child: ClipRRect(
            borderRadius: radius,
            child: ColoredBox(
              color: c.sf2,
              child: path == null
                  ? const SizedBox.expand()
                  : Image(
                      image: thumbnailImage(Uri.file(path)),
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                      errorBuilder: (_, _, _) => const SizedBox.expand(),
                    ),
            ),
          ),
        );
    }
  }
}

/// Contour plein de 2, à 2 de la vignette.
class _Outline extends CustomPainter {
  const _Outline({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    const offset = 2.0, stroke = 2.0;
    final rect = (Offset.zero & size).inflate(offset + stroke / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(radius + offset)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_Outline old) =>
      old.color != color || old.radius != radius;
}

/// Contour tireté de 1, à l'intérieur de la vignette.
class _DashedBorder extends CustomPainter {
  const _DashedBorder({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    const dash = 3.0, gap = 3.0;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.5),
          Radius.circular(radius),
        ),
      );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = color;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += dash + gap) {
        canvas.drawPath(
          metric.extractPath(d, math.min(d + dash, metric.length)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) =>
      old.color != color || old.radius != radius;
}
