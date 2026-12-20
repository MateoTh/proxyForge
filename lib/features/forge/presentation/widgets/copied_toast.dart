import '../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_shadow.dart';
import '../theme/forge_text.dart';

/// Toast « Decklist copiée — collez-la dans Moxfield, Archidekt… » (FT-097
/// T3), repris par l'Aperçu desktop (FT-098) : 40 de haut, en inverse.
class CopiedToast extends StatelessWidget {
  const CopiedToast({super.key});

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      key: ForgeKeys.copiedToast,
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: c.tip,
        boxShadow: ForgeShadow.ofColors(ForgeColors.of(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          Icon(ForgeIcons.check, size: 16, color: c.tipFg),
          Text(
            AppStrings.of(context).decklistCopiedToast,
            softWrap: false,
            style: ForgeText.ui(ForgeSize.body, color: c.tipFg),
          ),
        ],
      ),
    );
  }
}
