import '../../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

import '../../../../forge/presentation/mobile/widgets/mobile_buttons.dart';
import '../../../../forge/presentation/mobile/widgets/mobile_footer.dart';
import '../../../../forge/presentation/mobile/widgets/mobile_top_bar.dart';
import '../../../../forge/presentation/theme/forge_colors.dart';
import '../../../../forge/presentation/theme/forge_icons.dart';
import '../../../../forge/presentation/theme/forge_text.dart';
import '../../../domain/models/print_event.dart';
import '../../cubit/token_print_state.dart';
import '../token_print_formats.dart';
import '../token_print_keys.dart';

/// Impression (FT-104, TH4 et TH5) : barre « Impression » ; en cours (et en
/// pause), compteur géant « 5 / 12 jetons », barre 6, ticket courant, aide,
/// « Annuler » ; en échec ou terminée, icône, titre `display`, texte et deux
/// actions.
class MobilePrintScreen extends StatelessWidget {
  const MobilePrintScreen({
    super.key,
    required this.run,
    required this.onCancel,
    required this.onRetry,
    required this.onBack,
    required this.onPrintAgain,
    required this.onNewSeries,
  });

  final PrintRunState run;
  final VoidCallback onCancel;
  final VoidCallback onRetry;
  final VoidCallback onBack;
  final VoidCallback onPrintAgain;
  final VoidCallback onNewSeries;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Column(
      key: TokenPrintKeys.printScreen,
      children: [
        MobileTopBar(
          onSettings: null,
          showSettings: false,
          title: AppStrings.of(context).printTitle,
        ),
        ...switch (run.status) {
          PrintRunStatus.running ||
          PrintRunStatus.paused => _running(context, c),
          PrintRunStatus.done => _done(context, c),
          PrintRunStatus.failed => _failed(context, c),
        },
      ],
    );
  }

  List<Widget> _running(BuildContext context, ForgeColors c) {
    final paused = run.status == PrintRunStatus.paused;
    final ticket = run.ticket;
    return [
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 28, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              // Jamais coupé (charte) : faute de place, le groupe rétrécit.
              SizedBox(
                height: ForgeSize.hero * 0.92,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.bottomLeft,
                  child: Row(
                    key: TokenPrintKeys.printCounter,
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    spacing: 10,
                    children: [
                      Text(
                        printCounterValue(run.current + 1, run.total),
                        softWrap: false,
                        style: ForgeText.display(ForgeSize.hero, color: c.fg1),
                      ),
                      Text(
                        AppStrings.of(context).printCounterUnit(run.total),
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
              // FT-091 : barre à rayon 0, `pr` sur `sf2` ; en pause, `fg4`.
              LinearProgressIndicator(
                value: run.fraction,
                minHeight: 6,
                color: paused ? c.fg4 : null,
              ),
              Text(
                AppStrings.of(
                  context,
                ).printCopyLabel(ticket.art.name, ticket.copy, ticket.copies),
                style: ForgeText.ui(
                  ForgeSize.body,
                  color: c.fg1,
                  weight: FontWeight.w700,
                ),
              ),
              Text(
                AppStrings.of(context).keepAppOpenLabel,
                style: ForgeText.ui(ForgeSize.body, color: c.fg3),
              ),
              if (paused)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: c.sf2,
                    border: Border(left: BorderSide(color: c.fg3, width: 3)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 10,
                    children: [
                      Icon(Icons.pause, size: 18, color: c.fg3),
                      Expanded(
                        child: Text(
                          AppStrings.of(context).printPausedLabel,
                          style: ForgeText.ui(ForgeSize.body, color: c.fg3),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
      MobileFooter(
        child: SizedBox(
          width: double.infinity,
          child: MobileSecondaryButton(
            key: TokenPrintKeys.printCancel,
            label: AppStrings.of(context).cancelLabel,
            height: 48,
            onPressed: onCancel,
          ),
        ),
      ),
    ];
  }

  List<Widget> _done(BuildContext context, ForgeColors c) => [
    Expanded(
      child: _Outcome(
        color: c.ok,
        icon: Icons.check_circle_outline,
        title: AppStrings.of(context).printedLabel(run.total),
        body: Text.rich(
          TextSpan(
            style: ForgeText.ui(ForgeSize.body, color: c.fg3),
            children: [
              TextSpan(
                text: AppStrings.of(context)
                    .printedDetailLabel(run.distinctTokens, run.total),
              ),
              TextSpan(
                text: run.printerName,
                style: ForgeText.mono(ForgeSize.body, color: c.fg3),
              ),
            ],
          ),
        ),
      ),
    ),
    _Actions(
      primary: AppStrings.of(context).printAgainLabel,
      primaryKey: TokenPrintKeys.printAgain,
      onPrimary: onPrintAgain,
      secondary: AppStrings.of(context).newSeriesLabel,
      secondaryKey: TokenPrintKeys.printNewSeries,
      onSecondary: onNewSeries,
    ),
  ];

  List<Widget> _failed(BuildContext context, ForgeColors c) {
    final kind = switch (run.reason) {
      PrinterFailureReason.stalled => PrintFailureKind.stalled,
      PrinterFailureReason.connectFailed => PrintFailureKind.connect,
      _ => PrintFailureKind.lost,
    };
    final (title, body) = AppStrings.of(context)
        .printFailureCopy(kind, run.printerName, run.current + 1, run.total);
    return [
      Expanded(
        child: _Outcome(
          color: c.er,
          icon: kind == PrintFailureKind.lost
              ? Icons.power_off_outlined
              : Icons.highlight_off,
          title: title,
          body: Text(body, style: ForgeText.ui(ForgeSize.body, color: c.fg3)),
        ),
      ),
      _Actions(
        primary: AppStrings.of(context).retryLabel,
        primaryKey: TokenPrintKeys.printRetry,
        onPrimary: onRetry,
        secondary: AppStrings.of(context).backToSeriesLabel,
        secondaryKey: TokenPrintKeys.printBack,
        onSecondary: onBack,
      ),
    ];
  }
}

/// Corps d'une issue (TH5) : marges 28 / 16, icône 24, titre `display`
/// `screen`, texte.
class _Outcome extends StatelessWidget {
  const _Outcome({
    required this.color,
    required this.icon,
    required this.title,
    required this.body,
  });

  final Color color;
  final IconData icon;
  final String title;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 28, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          Icon(icon, size: 24, color: color),
          Text(title, style: ForgeText.display(ForgeSize.screen, color: c.fg1)),
          body,
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.primary,
    required this.primaryKey,
    required this.onPrimary,
    required this.secondary,
    required this.secondaryKey,
    required this.onSecondary,
  });

  final String primary;
  final Key primaryKey;
  final VoidCallback onPrimary;
  final String secondary;
  final Key secondaryKey;
  final VoidCallback onSecondary;

  @override
  Widget build(BuildContext context) => MobileFooter(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        MobilePrimaryButton(
          key: primaryKey,
          label: primary,
          icon: ForgeIcons.refresh,
          onPressed: onPrimary,
        ),
        MobileSecondaryButton(
          key: secondaryKey,
          label: secondary,
          height: 48,
          onPressed: onSecondary,
        ),
      ],
    ),
  );
}
