import '../../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

import '../../../domain/crop_frame.dart';
import '../../cubit/forge_state.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../../widgets/card_tile.dart' show ThumbnailImage;
import '../../widgets/design_dialogs.dart' show CropCanvas;
import '../mobile_keys.dart';
import '../../widgets/card_format_scope.dart';

export 'mobile_import_sheet.dart';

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
                      AppStrings.of(context).cropCancelLabel,
                      style: ForgeText.ui(16, color: c.fg1),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      AppStrings.of(context).cropTitle,
                      textAlign: TextAlign.center,
                      style: ForgeText.ui(
                        17,
                        color: c.fg1,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    key: MobileKeys.cropConfirm,
                    onPressed: () => widget.onConfirm(_name.text),
                    child: Text(
                      AppStrings.of(context).cropUseLabel,
                      style: ForgeText.ui(
                        16,
                        color: c.fg1,
                        weight: FontWeight.w700,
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
                    AppStrings.of(context).cropMobileHint,
                    textAlign: TextAlign.center,
                    style: ForgeText.ui(12.5, color: c.fg3),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppStrings.of(context).cropNameLabel,
                    style: ForgeText.ui(12.5, color: c.fg4),
                  ),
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
                          AppStrings.of(context).cropStatus(
                            s.frame,
                            upscale: false,
                            format: CardFormatScope.of(context),
                          ),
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
