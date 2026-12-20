import '../../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../mobile_keys.dart';

/// Choix de la source d'une image (maquette E) : Photothèque, fichier ou Mes
/// designs. Rend l'action choisie, `null` si annulé.
enum ImportSource { photos, files, library }

Future<ImportSource?> showImportSheet(
  BuildContext context,
  String cardName, {
  int designCount = 0,
}) {
  final c = ForgeColors.of(context);
  return showModalBottomSheet<ImportSource>(
    context: context,
    backgroundColor: c.sf,
    barrierColor: c.scrim,
    elevation: 0,
    // FT-091 : feuille à angles droits ; FT-102 : filet haut `fg1`.
    shape: Border(top: BorderSide(color: c.fg1)),
    builder: (sheet) {
      Widget row(
        IconData icon,
        String title,
        String hint,
        ImportSource value,
      ) => InkWell(
        key: MobileKeys.importSource(value),
        onTap: () => Navigator.of(sheet).pop(value),
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.bd)),
          ),
          child: Row(
            spacing: 14,
            children: [
              Icon(icon, size: 22, color: c.fg3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  spacing: 2,
                  children: [
                    Text(
                      title,
                      style: ForgeText.ui(
                        ForgeSize.body,
                        color: c.fg1,
                        weight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      hint,
                      style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MobileSheetHeader(
              title: AppStrings.of(context).importDesignLabel,
              onClose: () => Navigator.of(sheet).pop(),
            ),
            row(
              ForgeIcons.image,
              AppStrings.of(context).importFromPhotos,
              AppStrings.of(context).importPhotosHint,
              ImportSource.photos,
            ),
            row(
              ForgeIcons.folder,
              AppStrings.of(context).importFilesLabel,
              AppStrings.of(context).importFilesHint,
              ImportSource.files,
            ),
            row(
              ForgeIcons.images,
              AppStrings.of(context).designsTitle,
              AppStrings.of(context).designsForCardLabel(designCount, cardName),
              ImportSource.library,
            ),
            const SizedBox(height: 16),
          ],
        ),
      );
    },
  );
}

/// En-tête des feuilles mobiles (FT-102, MB6 et MB10) : poignée 36 × 4
/// `bd` à 8 du haut, puis une ligne de 52 au filet bas `bd` : titre `title`
/// gras sur une ligne et × 44 `fg1`.
class MobileSheetHeader extends StatelessWidget {
  const MobileSheetHeader({
    super.key,
    required this.title,
    required this.onClose,
    this.closeKey,
  });

  final String title;
  final VoidCallback onClose;
  final Key? closeKey;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Center(child: Container(width: 36, height: 4, color: c.bd)),
        ),
        Container(
          height: 52,
          padding: const EdgeInsets.only(left: 16, right: 6),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.bd)),
          ),
          child: Row(
            spacing: 10,
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(
                    ForgeSize.title,
                    color: c.fg1,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              SizedBox.square(
                dimension: 44,
                child: IconButton(
                  key: closeKey,
                  padding: EdgeInsets.zero,
                  style: IconButton.styleFrom(
                    shape: const RoundedRectangleBorder(),
                  ),
                  icon: Icon(ForgeIcons.x, size: 22, color: c.fg1),
                  onPressed: onClose,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
