import '../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../forge/presentation/theme/forge_colors.dart';
import '../../forge/presentation/theme/forge_icons.dart';
import '../../forge/presentation/widgets/inline_notice.dart';
import '../domain/app_version.dart';
import 'update_cubit.dart';
import 'update_keys.dart';
import 'update_state.dart';

/// Bandeau de mise à jour au-dessus de [child] (FT-115, contrat UI) :
/// h 40, fond `sf`, filet bas `bd`, marges 24 (80 à gauche sous macOS,
/// place des pastilles de la fenêtre) ; `InlineNotice` avec le lien
/// « Télécharger », croix 32 × 32 à droite. Sans version à annoncer, [child]
/// occupe tout. FT-135 : en attendant la maquette des états E1 à E6, seul
/// « disponible » fait le bandeau, au rendu et à l'action FT-115.
class UpdateBanner extends StatelessWidget {
  const UpdateBanner({super.key, required this.child});

  final Widget child;

  static const double height = 40;

  /// Marge gauche sous macOS : la barre de titre est transparente
  /// (FT-039), les pastilles de la fenêtre sont dans le bandeau. Même valeur
  /// que `WebAppBar.macPadLeft` (FT-107), égalité testée.
  static const double macPadLeft = 80;

  static const double padX = 24;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<UpdateCubit, UpdateState>(
      builder: (context, state) {
        if (state is! UpdateAvailable) return child;
        final version = state.version;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Bar(version: version),
            Expanded(child: child),
          ],
        );
      },
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.version});

  final AppVersion version;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final cubit = context.read<UpdateCubit>();
    final mac = Theme.of(context).platform == TargetPlatform.macOS;
    return Material(
      key: UpdateKeys.banner,
      color: c.sf,
      child: Container(
        height: UpdateBanner.height,
        padding: EdgeInsets.only(
          left: mac ? UpdateBanner.macPadLeft : UpdateBanner.padX,
          right: UpdateBanner.padX,
        ),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.bd)),
        ),
        child: Row(
          spacing: 8,
          children: [
            Expanded(
              child: InlineNotice(
                key: UpdateKeys.notice,
                color: c.wa,
                lead: AppStrings.of(context)
                    .updateAvailableLabel(version.toString()),
                action: AppStrings.of(context).updateDownloadLabel,
                onAction: cubit.download,
              ),
            ),
            Tooltip(
              message: AppStrings.of(context).updateDismissLabel,
              child: Semantics(
                button: true,
                label: AppStrings.of(context).updateDismissLabel,
                excludeSemantics: true,
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    key: UpdateKeys.dismiss,
                    behavior: HitTestBehavior.opaque,
                    onTap: cubit.dismiss,
                    child: SizedBox.square(
                      dimension: 32,
                      child: Icon(ForgeIcons.x, size: 16, color: c.fg3),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
