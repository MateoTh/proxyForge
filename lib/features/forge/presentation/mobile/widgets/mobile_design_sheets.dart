import 'package:flutter/material.dart';

import '../../../domain/crop_frame.dart';
import '../../cubit/forge_state.dart';
import '../../formats.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../../widgets/card_tile.dart' show ThumbnailImage;
import '../../widgets/design_dialogs.dart' show CropCanvas;
import '../mobile_keys.dart';

/// Choix de la source d'une image (maquette E) : Photothèque, fichier ou Mes
/// designs. Rend l'action choisie, `null` si annulé.
enum ImportSource { photos, files, library }

Future<ImportSource?> showImportSheet(BuildContext context, String cardName) {
  final c = ForgeColors.of(context);
  return showModalBottomSheet<ImportSource>(
    context: context,
    backgroundColor: c.sf,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheet) {
      Widget row(IconData icon, String label, ImportSource? value) => ListTile(
        leading: Icon(icon, color: value == null ? c.fg3 : c.prt),
        title: Text(
          label,
          style: ForgeText.ui(15, color: value == null ? c.fg3 : c.fg1),
        ),
        onTap: () => Navigator.of(sheet).pop(value),
      );
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(
                importSheetTitle(cardName),
                textAlign: TextAlign.center,
                style: ForgeText.ui(13, color: c.fg3),
              ),
            ),
            row(ForgeIcons.image, importFromPhotos, ImportSource.photos),
            row(ForgeIcons.folder, importFromFiles, ImportSource.files),
            row(ForgeIcons.images, designsTitle, ImportSource.library),
            row(ForgeIcons.x, cropCancelLabel, null),
          ],
        ),
      );
    },
  );
}

/// Feuille de cadrage plein cadre (maquette E) : Annuler · titre · Utiliser ;
/// pincer zoome, glisser déplace ; nom et statut sous l'image. Sans upscale,
/// une image petite est signalée en toutes lettres.
class MobileCropSheet extends StatefulWidget {
  const MobileCropSheet({
    super.key,
    required this.session,
    required this.thumbnailImage,
    required this.onChanged,
    required this.onConfirm,
    required this.onCancel,
  });

  final CropSession session;
  final ThumbnailImage thumbnailImage;
  final ValueChanged<CropFrame> onChanged;
  final ValueChanged<String> onConfirm;
  final VoidCallback onCancel;

  @override
  State<MobileCropSheet> createState() => _MobileCropSheetState();
}

class _MobileCropSheetState extends State<MobileCropSheet> {
  late final _name = TextEditingController(text: widget.session.suggestedName);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final s = widget.session;
    return Material(
      color: c.bg,
      child: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 52,
              child: Row(
                children: [
                  TextButton(
                    key: MobileKeys.cropCancel,
                    onPressed: widget.onCancel,
                    child: Text(
                      cropCancelLabel,
                      style: ForgeText.ui(16, color: c.prt),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      cropTitle,
                      textAlign: TextAlign.center,
                      style: ForgeText.ui(
                        17,
                        color: c.fg1,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton(
                    key: MobileKeys.cropConfirm,
                    onPressed: () => widget.onConfirm(_name.text),
                    child: Text(
                      cropUseLabel,
                      style: ForgeText.ui(
                        16,
                        color: c.prt,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  Center(
                    child: CropCanvas(
                      sourcePath: s.sourcePath,
                      frame: s.frame,
                      thumbnailImage: widget.thumbnailImage,
                      width: 240,
                      pinch: true,
                      onChanged: widget.onChanged,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    cropMobileHint,
                    textAlign: TextAlign.center,
                    style: ForgeText.ui(12.5, color: c.fg3),
                  ),
                  const SizedBox(height: 16),
                  Text(cropNameLabel, style: ForgeText.ui(12.5, color: c.fg4)),
                  TextField(
                    key: MobileKeys.cropName,
                    controller: _name,
                    enabled: s.replacing == null,
                    style: ForgeText.ui(16, color: c.fg1),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      Icon(
                        s.frame.isSmall
                            ? ForgeIcons.alert
                            : ForgeIcons.checkCircle,
                        size: 16,
                        color: s.frame.isSmall ? c.wa : c.ok,
                      ),
                      Expanded(
                        child: Text(
                          cropStatus(s.frame, upscale: false),
                          style: ForgeText.ui(13, color: c.fg2),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
