import 'package:flutter/material.dart';

import '../../domain/models/forge_settings.dart';
import '../../domain/models/upscayl_status.dart';
import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'forge_buttons.dart';

/// Rangée « Échelle » · « Modèle » · … · « Réglages… ».
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.settings,
    required this.upscayl,
    required this.settingsOpen,
    required this.onScale,
    required this.onModel,
    required this.onSettings,
  });

  final ForgeSettings settings;
  final UpscaylStatus upscayl;
  final bool settingsOpen;
  final ValueChanged<Scale> onScale;
  final ValueChanged<String> onModel;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final models = switch (upscayl) {
      UpscaylDetected(:final models) => models,
      _ => const <String>[],
    };
    return Row(
      spacing: 20,
      children: [
        Row(
          spacing: 10,
          children: [
            Text('Échelle', style: ForgeText.ui(13, color: c.fg3)),
            _ScaleSegmented(selected: settings.scale, onChanged: onScale),
          ],
        ),
        Row(
          spacing: 10,
          children: [
            Text('Modèle', style: ForgeText.ui(13, color: c.fg3)),
            _ModelMenu(
              models: models,
              selected: settings.model,
              onChanged: onModel,
            ),
          ],
        ),
        const Spacer(),
        ForgeSecondaryButton(
          key: ForgeKeys.settingsButton,
          label: 'Réglages…',
          icon: ForgeIcons.gear,
          active: settingsOpen,
          onPressed: onSettings,
        ),
      ],
    );
  }
}

class _ScaleSegmented extends StatelessWidget {
  const _ScaleSegmented({required this.selected, required this.onChanged});

  final Scale selected;
  final ValueChanged<Scale> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      height: 32,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        border: Border.all(color: c.bd),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          for (final scale in Scale.values)
            InkWell(
              onTap: () => onChanged(scale),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: scale == selected ? 12 : 14,
                ),
                decoration: BoxDecoration(
                  color: scale == selected ? c.prbg : null,
                  border: scale == Scale.values.first
                      ? null
                      : Border(left: BorderSide(color: c.bd)),
                ),
                alignment: Alignment.center,
                child: Row(
                  spacing: 6,
                  children: [
                    if (scale == selected)
                      Icon(ForgeIcons.check, size: 14, color: c.prt),
                    Text(
                      scale.label,
                      style: ForgeText.ui(
                        13,
                        color: scale == selected ? c.prt : c.fg2,
                        weight: FontWeight.w500,
                      ),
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

class _ModelMenu extends StatelessWidget {
  const _ModelMenu({
    required this.models,
    required this.selected,
    required this.onChanged,
  });

  final List<String> models;
  final String? selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final enabled = models.isNotEmpty;
    final field = Container(
      height: 32,
      width: 210,
      padding: const EdgeInsets.only(left: 12, right: 10),
      decoration: BoxDecoration(
        color: c.sf,
        border: Border.all(color: c.bd),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        spacing: 10,
        children: [
          Expanded(
            child: Text(
              selected ?? '—',
              overflow: TextOverflow.ellipsis,
              style: ForgeText.mono(12.5, color: enabled ? c.fg1 : c.fg4),
            ),
          ),
          Icon(ForgeIcons.chevDown, size: 16, color: c.fg4),
        ],
      ),
    );
    if (!enabled) return field;
    return PopupMenuButton<String>(
      tooltip: '',
      position: PopupMenuPosition.under,
      onSelected: onChanged,
      itemBuilder: (_) => [
        for (final m in models)
          PopupMenuItem(
            value: m,
            height: 32,
            child: Text(m, style: ForgeText.mono(12.5, color: c.fg1)),
          ),
      ],
      child: field,
    );
  }
}
