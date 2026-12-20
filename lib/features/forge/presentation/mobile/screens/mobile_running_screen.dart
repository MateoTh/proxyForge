import '../../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

import '../../cubit/forge_state.dart';
import '../../forge_keys.dart';
import '../../motion/phase_motion.dart';
import '../../motion/running_motion.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_text.dart';
import '../../widgets/card_tile.dart';
import '../../widgets/running_view.dart';
import '../mobile_keys.dart';
import '../widgets/mobile_buttons.dart';
import '../widgets/mobile_footer.dart';
import '../widgets/mobile_top_bar.dart';
import '../../widgets/card_format_scope.dart';

/// En cours (FT-101, `refs/maquette` page 6, MB3) : barre au nom du deck,
/// compteur héros et sa barre, les quatre étapes (sans l'upscale), grille
/// des images, aide ; pied « Annuler ». Compteur, détails et vignettes sont
/// ceux du desktop (FT-096).
class MobileRunningScreen extends StatelessWidget {
  const MobileRunningScreen({
    super.key,
    required this.state,
    required this.onCancel,
    required this.thumbnailImage,
  });

  final ForgeState state;
  final VoidCallback onCancel;
  final ThumbnailImage thumbnailImage;

  static const int columns = 5;
  static const double gap = 8;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final counter = runCounter(state, strings: AppStrings.of(context));
    final steps = [
      for (final step in state.steps)
        if (step.step != ForgeStep.upscale) step,
    ];
    final tiles = runTiles(state);
    return Column(
      children: [
        MobileTopBar(
          onSettings: null,
          showSettings: false,
          title: AppStrings.of(context).mobileDeckTitle(state.input),
        ),
        // FT-128 (MA13) : le corps glisse, barre et pied restent.
        Expanded(
          child: PhaseSlide(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: [
                  // Jamais coupé ni replié (charte, règle 7) : faute de place,
                  // le groupe rétrécit.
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
                                  style: ForgeText.display(
                                    ForgeSize.hero,
                                    color: c.fg1,
                                  ),
                                ),
                                Text(
                                  counter.unit,
                                  softWrap: false,
                                  // La maquette dessine 32, hors échelle : `screen`, et le
                                  // groupe rétrécit (journal de pivot).
                                  style: ForgeText.display(
                                    ForgeSize.screen,
                                    color: c.fg1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                  // FT-128 (MA5, P2) : la barre glisse au sein d'une étape.
                  RunProgressBar(
                    barKey: ForgeKeys.runBar,
                    fraction: state.run.fraction,
                    step: runActiveStep(state),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: c.bd)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Column(
                        children: [
                          for (final (i, step) in steps.indexed)
                            RunStepRow(
                              step: step,
                              number: i + 1,
                              detail: runStepDetail(
                                step,
                                state,
                                strings: AppStrings.of(context),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (tiles.isNotEmpty)
                    LayoutBuilder(
                      builder: (context, box) {
                        final width =
                            ((box.maxWidth - gap * (columns - 1)) / columns)
                                .floorToDouble();
                        return Wrap(
                          key: MobileKeys.runGrid,
                          spacing: gap,
                          runSpacing: gap,
                          children: [
                            for (final (i, tile) in tiles.indexed)
                              SizedBox(
                                width: width,
                                height:
                                    width /
                                    CardFormatScope.of(context).aspectRatio,
                                // FT-128 (MA5) : apparition quand l'image
                                // arrive.
                                child: RunTileMotion(
                                  index: i,
                                  look: tile.look,
                                  child: RunTileView(
                                    tile: tile,
                                    thumbnailImage: thumbnailImage,
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  Text(
                    AppStrings.of(context).mobileRunningHelp,
                    style: ForgeText.ui(
                      ForgeSize.caption,
                      color: c.fg3,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        MobileFooter(
          child: SizedBox(
            width: double.infinity,
            child: MobileSecondaryButton(
              key: MobileKeys.cancelButton,
              label: AppStrings.of(context).cancelLabel,
              height: 48,
              onPressed: onCancel,
            ),
          ),
        ),
      ],
    );
  }
}
