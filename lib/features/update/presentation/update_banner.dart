import '../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../forge/presentation/cubit/forge_cubit.dart';
import '../../forge/presentation/theme/forge_colors.dart';
import '../../forge/presentation/theme/forge_icons.dart';
import '../../forge/presentation/theme/forge_text.dart';
import '../../forge/presentation/widgets/inline_notice.dart';
import 'restart_block.dart';
import 'update_cubit.dart';
import 'update_keys.dart';
import 'update_state.dart';

/// Ce qui empêche « Redémarrer » : par défaut, la phase de la forge
/// (FT-135, Q4).
typedef RestartBlockOf = RestartBlock Function(BuildContext context);

RestartBlock _forgePhaseBlock(BuildContext context) =>
    restartBlockFor(context.select((ForgeCubit c) => c.state.phase));

/// Bandeau de mise à jour au-dessus de [child] (FT-115, contrat UI) :
/// h 40, fond `sf`, filet bas `bd`, marges 24 (80 à gauche sous macOS,
/// place des pastilles de la fenêtre). FT-135 : états E0 à E6 (contrat UI de
/// la spec) ; ligne au tracé d'`InlineNotice`, croix 32 × 32 à droite quand
/// l'état en a une, barre de 3 au bord bas pendant le téléchargement. Sans
/// état à montrer, [child] occupe tout.
class UpdateBanner extends StatelessWidget {
  const UpdateBanner({
    super.key,
    required this.child,
    this.blockOf = _forgePhaseBlock,
  });

  final Widget child;
  final RestartBlockOf blockOf;

  static const double height = 40;

  /// Marge gauche sous macOS : la barre de titre est transparente
  /// (FT-039), les pastilles de la fenêtre sont dans le bandeau. Même valeur
  /// que `WebAppBar.macPadLeft` (FT-107), égalité testée.
  static const double macPadLeft = 80;

  static const double padX = 24;

  /// Barre de progression (E2), comme celle de l'import d'un deck (FT-121).
  static const double progressHeight = 3;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<UpdateCubit, UpdateState>(
      builder: (context, state) {
        if (state is UpdateIdle) return child;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Bar(state: state, blockOf: blockOf),
            Expanded(child: child),
          ],
        );
      },
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.state, required this.blockOf});

  final UpdateState state;
  final RestartBlockOf blockOf;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final s = AppStrings.of(context);
    final cubit = context.read<UpdateCubit>();
    final mac = Theme.of(context).platform == TargetPlatform.macOS;

    final (Widget line, String? close, VoidCallback? onClose) = switch (state) {
      UpdateAvailable(:final version, :final automatic) => (
        InlineNotice(
          key: UpdateKeys.notice,
          color: c.wa,
          lead: s.updateAvailableLabel(version.toString()),
          action: automatic ? s.updateInstallLabel : s.updateDownloadLabel,
          onAction: automatic ? cubit.update : cubit.download,
        ),
        s.updateDismissLabel,
        cubit.dismiss,
      ),
      UpdateDownloading(:final version, :final percent) => (
        _Line(
          icon: ForgeIcons.download,
          color: c.fg2,
          lead: s.updateDownloadingLabel(
            version.toString(),
            s.percentText('$percent'),
          ),
          links: [(s.updateCancelLabel, cubit.cancel)],
        ),
        null,
        null,
      ),
      UpdateReady(:final version) => (
        _Line(
          icon: ForgeIcons.checkCircle,
          color: c.ok,
          lead: s.updateReadyLabel(version.toString()),
          links: [
            if (blockOf(context) == RestartBlock.none)
              (s.updateRestartLabel, cubit.restart),
          ],
          note: switch (blockOf(context)) {
            RestartBlock.none => null,
            RestartBlock.forge => s.updateBlockedByForgeLabel,
            RestartBlock.preview => s.updateBlockedByPreviewLabel,
          },
        ),
        null,
        null,
      ),
      UpdateFailed(:final version, :final atLaunch, :final canRetry) => (
        _Line(
          icon: ForgeIcons.alert,
          color: c.er,
          lead: atLaunch
              ? s.updateFailedAtLaunchLabel(version.toString())
              : s.updateFailedLabel,
          links: [
            if (canRetry) (s.updateRetryLabel, cubit.update),
            (s.updateManualLabel, cubit.download),
          ],
        ),
        s.updateHideLabel,
        cubit.acknowledge,
      ),
      UpdateDone(:final version) => (
        _Line(
          icon: ForgeIcons.checkCircle,
          color: c.ok,
          lead: s.updateDoneLabel(version.toString()),
          links: const [],
        ),
        s.updateHideLabel,
        cubit.acknowledge,
      ),
      UpdateIdle() => (const SizedBox.shrink(), null, null),
    };

    final progress = switch (state) {
      UpdateDownloading(:final percent) => percent / 100,
      _ => null,
    };

    return Material(
      key: UpdateKeys.banner,
      color: c.sf,
      child: Container(
        height: UpdateBanner.height,
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.bd)),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              padding: EdgeInsets.only(
                left: mac ? UpdateBanner.macPadLeft : UpdateBanner.padX,
                right: UpdateBanner.padX,
              ),
              child: Row(
                spacing: 8,
                children: [
                  Expanded(child: line),
                  if (close != null && onClose != null)
                    _Close(label: close, onTap: onClose),
                ],
              ),
            ),
            if (progress != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: -1,
                height: UpdateBanner.progressHeight,
                child: LinearProgressIndicator(
                  key: UpdateKeys.progress,
                  value: progress,
                  minHeight: UpdateBanner.progressHeight,
                  color: c.pr,
                  backgroundColor: Colors.transparent,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Ligne au tracé d'`InlineNotice` (icône 16, texte 14 `fg1`, « · » `fg3`,
/// liens soulignés), avec une autre icône, plusieurs liens et une [note]
/// non cliquable en `fg3`. Faute de place, elle rétrécit sans couper.
class _Line extends StatelessWidget {
  const _Line({
    required this.icon,
    required this.color,
    required this.lead,
    required this.links,
    this.note,
  });

  final IconData icon;
  final Color color;
  final String lead;
  final List<(String, VoidCallback)> links;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final text = ForgeText.ui(
      ForgeSize.body,
      color: c.fg1,
      height: ForgeSize.lineHeight,
    );
    final dot = Text('·', style: text.copyWith(color: c.fg3));
    return SizedBox(
      key: UpdateKeys.notice,
      height: InlineNotice.lineHeight,
      child: Align(
        alignment: Alignment.centerLeft,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            height: InlineNotice.lineHeight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                Icon(icon, size: 16, color: color),
                Text(lead, style: text, maxLines: 1),
                for (final (label, onTap) in links) ...[
                  dot,
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: onTap,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: text.copyWith(
                          decoration: TextDecoration.underline,
                          decorationColor: c.fg1,
                        ),
                      ),
                    ),
                  ),
                ],
                if (note case final note?) ...[
                  dot,
                  Text(
                    note,
                    key: UpdateKeys.blocked,
                    maxLines: 1,
                    style: text.copyWith(color: c.fg3),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Croix 32 × 32 (FT-115) : « Ignorer cette version » ou « Masquer ».
class _Close extends StatelessWidget {
  const _Close({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            key: UpdateKeys.dismiss,
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: SizedBox.square(
              dimension: 32,
              child: Icon(ForgeIcons.x, size: 16, color: c.fg3),
            ),
          ),
        ),
      ),
    );
  }
}
