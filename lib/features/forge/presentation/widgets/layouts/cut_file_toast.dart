import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../../l10n/app_strings.dart';
import '../../cubit/forge_state.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_shadow.dart';
import '../../theme/forge_text.dart';
import 'layout_keys.dart';

/// FT-137 L3 (H5) : « Fichier de coupe enregistré » ou « Le fichier de coupe
/// n'a pas pu être écrit. », comme le toast « Decklist copiée » (40 de
/// haut, en inverse) ; se ferme seul après [duration].
class CutFileToast extends StatefulWidget {
  const CutFileToast({
    super.key,
    required this.notice,
    required this.onDismiss,
    this.duration = const Duration(seconds: 4),
  });

  final CutFileNotice notice;
  final VoidCallback onDismiss;
  final Duration duration;

  @override
  State<CutFileToast> createState() => _CutFileToastState();
}

class _CutFileToastState extends State<CutFileToast> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, widget.onDismiss);
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final s = AppStrings.of(context);
    final saved = widget.notice == CutFileNotice.saved;
    return Container(
      key: LayoutKeys.cutFileToast,
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: c.tip,
        boxShadow: ForgeShadow.ofColors(c),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          Icon(
            saved ? ForgeIcons.check : ForgeIcons.alert,
            size: 16,
            color: saved ? c.tipFg : c.er,
          ),
          Text(
            saved ? s.cutFileSaved : s.cutFileFailed,
            softWrap: false,
            style: ForgeText.ui(ForgeSize.body, color: c.tipFg),
          ),
        ],
      ),
    );
  }
}
