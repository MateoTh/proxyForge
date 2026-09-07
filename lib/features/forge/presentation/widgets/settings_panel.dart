import 'package:flutter/material.dart';

import '../../domain/models/upscayl_status.dart';
import '../../domain/zip_naming.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'forge_buttons.dart';

/// Panneau droit 400 px : suffixe verso + aperçu, bleed, cache, Upscayl,
/// dossier de sortie.
class SettingsPanel extends StatefulWidget {
  const SettingsPanel({
    super.key,
    required this.state,
    required this.onClose,
    required this.onSuffix,
    required this.onClearCache,
    required this.onChooseUpscayl,
    required this.onChooseOutputDir,
  });

  final ForgeState state;
  final VoidCallback onClose;
  final ValueChanged<String> onSuffix;
  final VoidCallback onClearCache;
  final VoidCallback onChooseUpscayl;
  final VoidCallback onChooseOutputDir;

  static const previewName = 'Kambal, Profiteering Mayor';

  @override
  State<SettingsPanel> createState() => _SettingsPanelState();
}

class _SettingsPanelState extends State<SettingsPanel> {
  late final TextEditingController _suffix = TextEditingController(
    text: widget.state.settings.backSuffix,
  );

  @override
  void dispose() {
    _suffix.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final s = widget.state;
    final cache = s.cache;
    final upscaylPath =
        s.settings.upscaylOverride ??
        switch (s.upscayl) {
          UpscaylDetected(:final path) => path,
          _ => null,
        };
    final autoDetected =
        s.settings.upscaylOverride == null && s.upscayl is UpscaylDetected;
    final preview = zipFileName(
      name: SettingsPanel.previewName,
      copyIndex: 2,
      qty: 4,
      back: true,
      backSuffix: s.settings.backSuffix,
    );

    Widget divider() => Container(height: 1, color: c.hl);
    Text sectionTitle(String t) => Text(
      t,
      style: ForgeText.ui(13, color: c.fg1, weight: FontWeight.w600),
    );
    Text path(String? p) => Text(
      p ?? '—',
      overflow: TextOverflow.ellipsis,
      style: ForgeText.mono(12.5, color: c.fg2),
    );

    return Container(
      width: 400,
      decoration: BoxDecoration(
        color: c.sf,
        border: Border(left: BorderSide(color: c.hl)),
        boxShadow: const [
          BoxShadow(color: Color(0x14191E25), blurRadius: 1, spreadRadius: 1),
          BoxShadow(color: Color(0x1F191E25), blurRadius: 20),
          BoxShadow(
            color: Color(0x33191E25),
            blurRadius: 30,
            offset: Offset(0, 25),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            height: 52,
            padding: const EdgeInsets.only(left: 24, right: 16),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.hl)),
            ),
            child: Row(
              children: [
                Text(
                  'Réglages',
                  style: ForgeText.ui(
                    16,
                    color: c.fg1,
                    weight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                SizedBox.square(
                  dimension: 32,
                  child: IconButton(
                    key: ForgeKeys.settingsClose,
                    padding: EdgeInsets.zero,
                    style: IconButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: Icon(ForgeIcons.x, size: 18, color: c.fg3),
                    onPressed: widget.onClose,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 22,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      sectionTitle('Format de la face arrière'),
                      Row(
                        spacing: 10,
                        children: [
                          Text(
                            'Suffixe',
                            style: ForgeText.ui(13, color: c.fg3),
                          ),
                          Expanded(
                            child: SizedBox(
                              height: 32,
                              child: TextField(
                                key: ForgeKeys.suffixField,
                                controller: _suffix,
                                onChanged: widget.onSuffix,
                                textAlignVertical: TextAlignVertical.center,
                                style: ForgeText.mono(
                                  12.5,
                                  color: c.fg1,
                                  height: 1,
                                ),
                                cursorColor: c.pr,
                                decoration: InputDecoration(
                                  isDense: true,
                                  filled: true,
                                  fillColor: c.sf,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide(color: c.bd),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide(
                                      color: c.pr,
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 4,
                        children: [
                          Text('Aperçu', style: ForgeText.ui(12, color: c.fg4)),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: c.sf2,
                              border: Border.all(color: c.hl),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              preview,
                              overflow: TextOverflow.ellipsis,
                              style: ForgeText.mono(12.5, color: c.fg2),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        spacing: 6,
                        children: [
                          Icon(ForgeIcons.info, size: 14, color: c.fg4),
                          Expanded(
                            child: Text(
                              'Convention attendue par Proxxied non confirmée',
                              style: ForgeText.ui(12, color: c.fg4),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  divider(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 6,
                    children: [
                      sectionTitle('Fond perdu (bleed)'),
                      Text(
                        'Les images Scryfall sont sans bleed ; utiliser le '
                        'réglage de bleed côté Proxxied.',
                        style: ForgeText.ui(13, color: c.fg3, height: 1.5),
                      ),
                    ],
                  ),
                  divider(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      sectionTitle('Cache'),
                      Row(
                        spacing: 12,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 2,
                              children: [
                                path(cache?.path),
                                Text(
                                  cache == null
                                      ? '—'
                                      : '${formatBytes(cache.bytes)} · '
                                            '${cache.imageCount} images',
                                  style: ForgeText.ui(12, color: c.fg4),
                                ),
                              ],
                            ),
                          ),
                          ForgeSecondaryButton(
                            label: 'Vider le cache',
                            icon: ForgeIcons.trash,
                            onPressed: widget.onClearCache,
                          ),
                        ],
                      ),
                    ],
                  ),
                  divider(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      sectionTitle('Upscayl'),
                      Row(
                        spacing: 12,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 2,
                              children: [
                                path(upscaylPath),
                                if (autoDetected)
                                  Row(
                                    spacing: 5,
                                    children: [
                                      Icon(
                                        ForgeIcons.check,
                                        size: 14,
                                        color: c.ok,
                                      ),
                                      Flexible(
                                        child: Text(
                                          'Détecté automatiquement',
                                          overflow: TextOverflow.ellipsis,
                                          style: ForgeText.ui(12, color: c.fg4),
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                          ForgeSecondaryButton(
                            label: 'Choisir manuellement…',
                            onPressed: widget.onChooseUpscayl,
                          ),
                        ],
                      ),
                    ],
                  ),
                  divider(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      sectionTitle('Dossier de sortie'),
                      Row(
                        spacing: 12,
                        children: [
                          Expanded(child: path(s.settings.outputDir)),
                          ForgeSecondaryButton(
                            label: 'Modifier…',
                            onPressed: widget.onChooseOutputDir,
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
