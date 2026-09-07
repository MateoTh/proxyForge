import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'cubit/forge_cubit.dart';
import 'cubit/forge_state.dart';
import 'forge_keys.dart';
import 'theme/forge_colors.dart';
import 'theme/forge_icons.dart';
import 'widgets/drop_zone.dart';
import 'widgets/error_card.dart';
import 'widgets/forge_buttons.dart';
import 'widgets/run_summary.dart';
import 'widgets/settings_panel.dart';
import 'widgets/settings_row.dart';
import 'widgets/step_list.dart';
import 'widgets/success_banner.dart';
import 'widgets/upscayl_indicator.dart';
import 'widgets/warnings_panel.dart';

/// L'écran unique. Un formulaire, pas un assistant : le contenu dépend de
/// `ForgeState.phase`, le panneau Réglages se superpose.
class ForgePage extends StatefulWidget {
  const ForgePage({super.key});

  @override
  State<ForgePage> createState() => _ForgePageState();
}

class _ForgePageState extends State<ForgePage> {
  final _decklistFocus = FocusNode();

  @override
  void dispose() {
    _decklistFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return BlocBuilder<ForgeCubit, ForgeState>(
      builder: (context, state) {
        final cubit = context.read<ForgeCubit>();
        return Scaffold(
          backgroundColor: c.bg,
          body: Stack(
            children: [
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 16,
                    children: _content(context, state, cubit),
                  ),
                ),
              ),
              if (state.settingsOpen) ...[
                Positioned.fill(
                  child: GestureDetector(
                    key: ForgeKeys.settingsScrim,
                    behavior: HitTestBehavior.opaque,
                    onTap: cubit.closeSettings,
                    child: ColoredBox(color: c.scrim),
                  ),
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  bottom: 0,
                  child: SettingsPanel(
                    state: state,
                    onClose: cubit.closeSettings,
                    onSuffix: cubit.setBackSuffix,
                    onClearCache: cubit.clearCache,
                    onChooseUpscayl: cubit.chooseUpscaylManually,
                    onChooseOutputDir: cubit.chooseOutputDir,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  List<Widget> _content(
    BuildContext context,
    ForgeState state,
    ForgeCubit cubit,
  ) {
    switch (state.phase) {
      case ForgePhase.idle:
        return [
          ..._form(state, cubit, compact: false),
          const Spacer(),
          _Footer(
            child: ForgePrimaryButton(
              key: ForgeKeys.forgeButton,
              label: 'Forger',
              icon: ForgeIcons.hammer,
              onPressed: state.canForge ? cubit.forge : null,
            ),
          ),
        ];
      case ForgePhase.running:
        return [
          RunSummaryBar(state: state),
          StepList(steps: state.steps),
          const Spacer(),
          _Footer(
            child: ForgeSecondaryButton(
              key: ForgeKeys.cancelButton,
              label: 'Annuler',
              height: 36,
              horizontalPadding: 16,
              onPressed: cubit.cancel,
            ),
          ),
        ];
      case ForgePhase.done:
        final outcome = state.outcome!;
        return [
          RunSummaryBar(state: state),
          SuccessBanner(
            outcome: outcome,
            onReveal: cubit.reveal,
            onNewDecklist: cubit.newDecklist,
          ),
          if (!state.warnings.isEmpty)
            Flexible(
              child: SingleChildScrollView(
                child: WarningsPanel(warnings: state.warnings),
              ),
            ),
        ];
      case ForgePhase.failed:
        return [
          ..._form(state, cubit, compact: true),
          ErrorCard(
            failure: state.failure!,
            onRetry: cubit.retry,
            onEdit: _decklistFocus.requestFocus,
          ),
          const Spacer(),
          _Footer(
            child: ForgePrimaryButton(
              key: ForgeKeys.forgeButton,
              label: 'Forger',
              icon: ForgeIcons.hammer,
              onPressed: state.canForge ? cubit.forge : null,
            ),
          ),
        ];
    }
  }

  List<Widget> _form(
    ForgeState state,
    ForgeCubit cubit, {
    required bool compact,
  }) {
    return [
      DropZone(
        compact: compact,
        onPick: cubit.pickFile,
        onDropped: (name, text) => cubit.loadFile(name: name, text: text),
      ),
      if (!compact) const OrDivider(),
      DecklistField(
        key: ForgeKeys.decklistField,
        height: compact ? 132 : 118,
        text: state.input.text ?? '',
        focusNode: _decklistFocus,
        onChanged: cubit.pasteText,
      ),
      SettingsRow(
        settings: state.settings,
        upscayl: state.upscayl,
        settingsOpen: state.settingsOpen,
        onScale: cubit.setScale,
        onModel: cubit.setModel,
        onSettings: cubit.openSettings,
      ),
      UpscaylIndicator(
        status: state.upscayl,
        onContinueWithout: cubit.continueWithoutUpscale,
      ),
    ];
  }
}

/// Pied collé en bas : trait `hl`, bouton aligné à droite.
class _Footer extends StatelessWidget {
  const _Footer({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      padding: const EdgeInsets.only(top: 16),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.hl)),
      ),
      child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [child]),
    );
  }
}
