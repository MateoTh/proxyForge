import '../../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

import '../../../../forge/presentation/mobile/widgets/mobile_import_sheet.dart'
    show MobileSheetHeader;

import '../../../../forge/presentation/mobile/widgets/mobile_buttons.dart';
import '../../../../forge/presentation/theme/forge_colors.dart';
import '../../../../forge/presentation/theme/forge_icons.dart';
import '../../../../forge/presentation/theme/forge_text.dart';
import '../../../domain/ports/printer_link.dart';
import '../../cubit/token_print_state.dart';
import '../token_print_keys.dart';

/// Feuille « Imprimante » (FT-104, TH3) : cadre des feuilles mobiles, en-tête
/// 52 ; appareils compatibles, non pris en charge, puis « Autres appareils »
/// en lignes de 60 ; ou un message (Bluetooth désactivé, autorisation
/// refusée, aucune imprimante, FT-072).
class PrinterPickerSheet extends StatelessWidget {
  const PrinterPickerSheet({
    super.key,
    required this.picker,
    required this.onClose,
    required this.onChoose,
    required this.onToggleOthers,
    required this.onRescan,
    required this.onOpenSettings,
    this.connectedId,
  });

  final PrinterPickerState picker;
  final VoidCallback onClose;
  final ValueChanged<PrinterDevice> onChoose;
  final VoidCallback onToggleOthers;
  final VoidCallback onRescan;
  final VoidCallback onOpenSettings;

  /// Imprimante associée et connectée : « Compatible · connectée ».
  final String? connectedId;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final scanning = picker.status == PickerStatus.scanning;
    return Container(
      key: TokenPrintKeys.pickerSheet,
      decoration: BoxDecoration(
        color: c.sf,
        border: Border(top: BorderSide(color: c.fg1)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MobileSheetHeader(
              title: AppStrings.of(context).pickerTitle,
              onClose: onClose,
              closeKey: TokenPrintKeys.pickerClose,
            ),
            if (scanning)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Row(
                  spacing: 8,
                  children: [
                    const SizedBox.square(
                      dimension: 13,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    Flexible(
                      child: Text(
                        AppStrings.of(context).scanningLabel,
                        overflow: TextOverflow.ellipsis,
                        style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                      ),
                    ),
                  ],
                ),
              ),
            switch (picker.status) {
              PickerStatus.bluetoothOff => _Message(
                icon: Icons.bluetooth_disabled,
                title: AppStrings.of(context).bluetoothOffTitle,
                body: AppStrings.of(context).bluetoothOffBody,
              ),
              PickerStatus.denied => _Message(
                icon: Icons.lock_outline,
                title: AppStrings.of(context).bluetoothDeniedTitle,
                body: AppStrings.of(context).bluetoothDeniedBody,
                action: AppStrings.of(context).openSettingsLabel,
                onAction: onOpenSettings,
              ),
              PickerStatus.unsupported => _Message(
                icon: Icons.lock_outline,
                title: AppStrings.of(context).bluetoothDeniedTitle,
                body: AppStrings.of(context).bluetoothDeniedBody,
              ),
              PickerStatus.notFound => _Message(
                icon: Icons.print_disabled_outlined,
                title: AppStrings.of(context).noPrinterFoundTitle,
                body: AppStrings.of(context).noPrinterFoundBody,
                action: AppStrings.of(context).relaunchLabel,
                onAction: onRescan,
              ),
              PickerStatus.scanning ||
              PickerStatus.done => _devices(context, c),
            },
          ],
        ),
      ),
    );
  }

  Widget _devices(BuildContext context, ForgeColors c) {
    final others = picker.others;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final d in picker.compatible)
            PrinterDeviceRow(
              device: d,
              compatible: true,
              connected: d.id == connectedId,
              onTap: () => onChoose(d),
            ),
          for (final d in picker.unsupported)
            PrinterDeviceRow(device: d, compatible: false, onTap: () {}),
          if (others.isNotEmpty)
            _SheetRow(
              key: TokenPrintKeys.otherDevices,
              title: AppStrings.of(context).otherDevicesLabel,
              detail: AppStrings.of(context).nearbyDevicesLabel(others.length),
              chevron: picker.othersOpen
                  ? Icons.expand_more
                  : ForgeIcons.chevRight,
              onTap: onToggleOthers,
            ),
          if (picker.othersOpen)
            for (final d in others)
              Opacity(opacity: .5, child: _SheetRow(title: d.name)),
        ],
      ),
    );
  }
}

/// Ligne d'appareil (FT-104, TH3) : 60 au moins, filet bas ; nom `body` gras
/// (`fg3` si non pris en charge, ligne inerte), détail `caption` `fg3`,
/// chevron si on peut la choisir.
class PrinterDeviceRow extends StatelessWidget {
  const PrinterDeviceRow({
    super.key,
    required this.device,
    required this.compatible,
    required this.onTap,
    this.connected = false,
  });

  final PrinterDevice device;
  final bool compatible;
  final bool connected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _SheetRow(
    key: TokenPrintKeys.deviceRow(device.id),
    title: device.name,
    detail: !compatible
        ? AppStrings.of(context).unsupportedModelLabel
        : connected
        ? AppStrings.of(context).connectedDeviceLabel
        : AppStrings.of(context).compatibleLabel,
    muted: !compatible,
    chevron: compatible ? ForgeIcons.chevRight : null,
    onTap: compatible ? onTap : null,
  );
}

/// Ligne de feuille : 60 au moins, marges 0 / 16, filet bas `bd`.
class _SheetRow extends StatelessWidget {
  const _SheetRow({
    super.key,
    required this.title,
    this.detail,
    this.chevron,
    this.onTap,
    this.muted = false,
  });

  final String title;
  final String? detail;
  final IconData? chevron;
  final VoidCallback? onTap;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final detail = this.detail;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.bd)),
        ),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(
                      ForgeSize.body,
                      color: muted ? c.fg3 : c.fg1,
                      weight: FontWeight.w700,
                    ),
                  ),
                  if (detail != null)
                    Text(
                      detail,
                      style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                    ),
                ],
              ),
            ),
            if (chevron case final icon?) Icon(icon, size: 18, color: c.fg3),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.body,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String body;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final action = this.action;
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 20, 32, 28),
      child: Column(
        spacing: 12,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: c.sf2),
            child: Icon(icon, size: 28, color: c.fg3),
          ),
          Text(
            title,
            textAlign: TextAlign.center,
            style: ForgeText.ui(
              ForgeSize.body,
              color: c.fg1,
              weight: FontWeight.w700,
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 290),
            child: Text(
              body,
              textAlign: TextAlign.center,
              style: ForgeText.ui(ForgeSize.body, color: c.fg3, height: 1.5),
            ),
          ),
          if (action != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              // FT-091 : réglages et choix de l'imprimante passent à l'encre ;
              // seul « Imprimer » porte l'orange.
              child: MobileSecondaryButton(
                key: TokenPrintKeys.pickerAction,
                label: action,
                onPressed: onAction,
                height: 44,
                horizontalPadding: 16,
              ),
            ),
        ],
      ),
    );
  }
}
