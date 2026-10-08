import 'package:flutter/material.dart';

import '../../../../forge/presentation/mobile/widgets/mobile_buttons.dart';
import '../../../../forge/presentation/mobile/widgets/mobile_footer.dart';
import '../../../../forge/presentation/theme/forge_colors.dart';
import '../../../../forge/presentation/theme/forge_icons.dart';
import '../../../../forge/presentation/theme/forge_text.dart';
import '../../../domain/models/print_event.dart';
import '../../cubit/token_print_state.dart';
import '../token_print_formats.dart';
import '../token_print_keys.dart';
import '../widgets/ticket_paper.dart';

/// Impression (FT-072, maquette rangée 7) : en cours (et en pause),
/// terminée, ou en échec.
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
        SizedBox(
          height: 52,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                printTitle,
                style: ForgeText.ui(
                  17,
                  color: c.fg1,
                  weight: FontWeight.w600,
                ).copyWith(letterSpacing: -0.02 * 17),
              ),
            ),
          ),
        ),
        ...switch (run.status) {
          PrintRunStatus.running || PrintRunStatus.paused => _running(c),
          PrintRunStatus.done => _done(c),
          PrintRunStatus.failed => _failed(c),
        },
      ],
    );
  }

  List<Widget> _running(ForgeColors c) {
    final paused = run.status == PrintRunStatus.paused;
    final ticket = run.ticket;
    return [
      Expanded(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              spacing: 20,
              children: [
                TicketPaper(
                  key: TokenPrintKeys.printTicket,
                  width: 132,
                  png: ticket.png,
                ),
                Column(
                  spacing: 4,
                  children: [
                    Text(
                      printProgressLabel(run.current + 1, run.total),
                      textAlign: TextAlign.center,
                      style: ForgeText.ui(
                        20,
                        color: c.fg1,
                        weight: FontWeight.w600,
                      ).copyWith(letterSpacing: -0.01 * 20),
                    ),
                    Text(
                      printCopyLabel(
                        ticket.art.name,
                        ticket.copy,
                        ticket.copies,
                      ),
                      style: ForgeText.ui(14, color: c.fg3),
                    ),
                  ],
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(9999),
                  child: LinearProgressIndicator(
                    value: run.fraction,
                    minHeight: 4,
                    backgroundColor: c.hl,
                    color: paused ? c.fg4 : c.pr,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    Icon(Icons.bluetooth, size: 16, color: c.fg3),
                    Text(
                      run.printerName,
                      style: ForgeText.mono(
                        13,
                        color: c.fg3,
                        weight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                if (paused)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: c.sf,
                      border: Border.all(color: c.hl),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 10,
                      children: [
                        Icon(Icons.pause, size: 18, color: c.fg3),
                        Expanded(
                          child: Text(
                            printPausedLabel,
                            style: ForgeText.ui(
                              13.5,
                              color: c.fg3,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Icon(ForgeIcons.info, size: 16, color: c.fg4),
            Expanded(
              child: Text(
                keepAppOpenLabel,
                style: ForgeText.ui(13, color: c.fg4, height: 1.45),
              ),
            ),
          ],
        ),
      ),
      MobileFooter(
        child: MobileSecondaryButton(
          key: TokenPrintKeys.printCancel,
          label: cancelLabel,
          radius: 12,
          onPressed: onCancel,
        ),
      ),
    ];
  }

  List<Widget> _done(ForgeColors c) => [
    Expanded(
      child: _Outcome(
        badge: c.okbg,
        color: c.ok,
        icon: Icons.check_circle_outline,
        title: printedLabel(run.total),
        body: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            Text(
              printedDetailLabel(run.distinctTokens, run.total),
              style: ForgeText.ui(14, color: c.fg3),
            ),
            Text(run.printerName, style: ForgeText.mono(13, color: c.fg3)),
          ],
        ),
      ),
    ),
    _Actions(
      primary: printAgainLabel,
      primaryKey: TokenPrintKeys.printAgain,
      onPrimary: onPrintAgain,
      secondary: newSeriesLabel,
      secondaryKey: TokenPrintKeys.printNewSeries,
      onSecondary: onNewSeries,
    ),
  ];

  List<Widget> _failed(ForgeColors c) {
    final kind = switch (run.reason) {
      PrinterFailureReason.stalled => PrintFailureKind.stalled,
      PrinterFailureReason.connectFailed => PrintFailureKind.connect,
      _ => PrintFailureKind.lost,
    };
    final (title, body) = printFailureCopy(
      kind,
      run.printerName,
      run.current + 1,
      run.total,
    );
    return [
      Expanded(
        child: _Outcome(
          badge: c.erbg,
          color: c.er,
          icon: kind == PrintFailureKind.lost
              ? Icons.power_off_outlined
              : Icons.highlight_off,
          title: title,
          body: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300),
            child: Text(
              body,
              textAlign: TextAlign.center,
              style: ForgeText.ui(14, color: c.fg3, height: 1.5),
            ),
          ),
        ),
      ),
      _Actions(
        primary: retryLabel,
        primaryKey: TokenPrintKeys.printRetry,
        onPrimary: onRetry,
        secondary: backToSeriesLabel,
        secondaryKey: TokenPrintKeys.printBack,
        onSecondary: onBack,
      ),
    ];
  }
}

class _Outcome extends StatelessWidget {
  const _Outcome({
    required this.badge,
    required this.color,
    required this.icon,
    required this.title,
    required this.body,
  });

  final Color badge;
  final Color color;
  final IconData icon;
  final String title;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 0, 32, 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 14,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: badge, shape: BoxShape.circle),
              child: Icon(icon, size: 28, color: color),
            ),
            Text(
              title,
              textAlign: TextAlign.center,
              style: ForgeText.ui(
                20,
                color: c.fg1,
                weight: FontWeight.w600,
              ).copyWith(letterSpacing: -0.01 * 20),
            ),
            body,
          ],
        ),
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
          icon: Icons.refresh,
          onPressed: onPrimary,
        ),
        MobileSecondaryButton(
          key: secondaryKey,
          label: secondary,
          radius: 12,
          onPressed: onSecondary,
        ),
      ],
    ),
  );
}
