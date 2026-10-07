import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../forge/presentation/theme/forge_colors.dart';
import '../../../../forge/presentation/theme/forge_text.dart';
import '../../../domain/ticket_series.dart';
import '../token_print_formats.dart';
import '../token_print_keys.dart';
import '../widgets/ticket_paper.dart';
import 'mobile_token_print_screen.dart' show PrintSeriesFooter;

/// « Bande à imprimer » (FT-071, maquette 5d) : la bande réelle, 220 de
/// large, défilante ; même pied que la série.
class MobileStripScreen extends StatelessWidget {
  const MobileStripScreen({
    super.key,
    required this.tickets,
    required this.png,
    required this.onBack,
    this.onPrint,
  });

  final int tickets;

  /// `null` pendant l'empilement.
  final Uint8List? png;
  final VoidCallback onBack;
  final VoidCallback? onPrint;

  /// Hauteur de la bande en points (`stackTickets`).
  static int stripHeight(int tickets) =>
      tickets * 536 + (tickets - 1) * seriesGap;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Column(
      children: [
        SizedBox(
          height: 52,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              spacing: 4,
              children: [
                SizedBox.square(
                  dimension: 44,
                  child: IconButton(
                    key: TokenPrintKeys.stripBack,
                    onPressed: onBack,
                    padding: EdgeInsets.zero,
                    style: IconButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: Icon(Icons.chevron_left, size: 26, color: c.prt),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 1,
                  children: [
                    Text(
                      stripTitle,
                      style: ForgeText.ui(
                        17,
                        color: c.fg1,
                        weight: FontWeight.w600,
                        height: 1.2,
                      ).copyWith(letterSpacing: -0.02 * 17),
                    ),
                    Text(
                      stripSubtitleLabel(tickets),
                      style: ForgeText.ui(12, color: c.fg3, height: 1.2),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              spacing: 12,
              children: [
                Text(
                  stripNote,
                  textAlign: TextAlign.center,
                  style: ForgeText.ui(12.5, color: c.fg3),
                ),
                TicketPaper(
                  key: TokenPrintKeys.stripImage,
                  width: 220,
                  aspectRatio: 384 / stripHeight(tickets < 1 ? 1 : tickets),
                  png: png,
                  child: png == null
                      ? Align(
                          alignment: Alignment.topCenter,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 40),
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: c.pr,
                            ),
                          ),
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
        PrintSeriesFooter(tickets: tickets, onPrint: onPrint),
      ],
    );
  }
}
