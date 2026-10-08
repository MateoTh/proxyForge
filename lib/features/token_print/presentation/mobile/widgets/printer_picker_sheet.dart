import 'package:flutter/material.dart';

import '../../../../forge/presentation/mobile/widgets/mobile_buttons.dart';
import '../../../../forge/presentation/theme/forge_colors.dart';
import '../../../../forge/presentation/theme/forge_icons.dart';
import '../../../../forge/presentation/theme/forge_text.dart';
import '../../../domain/ports/printer_link.dart';
import '../../cubit/token_print_state.dart';
import '../token_print_formats.dart';
import '../token_print_keys.dart';

/// Feuille « Imprimante » (FT-072, maquette rangée 6) : appareils
/// compatibles, non pris en charge, autres ; ou un message (Bluetooth
/// désactivé, autorisation refusée, aucune imprimante).
class PrinterPickerSheet extends StatelessWidget {
  const PrinterPickerSheet({
    super.key,
    required this.picker,
    required this.onClose,
    required this.onChoose,
    required this.onToggleOthers,
    required this.onRescan,
    required this.onOpenSettings,
  });

  final PrinterPickerState picker;
  final VoidCallback onClose;
  final ValueChanged<PrinterDevice> onChoose;
  final VoidCallback onToggleOthers;
  final VoidCallback onRescan;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final scanning = picker.status == PickerStatus.scanning;
    return Container(
      key: TokenPrintKeys.pickerSheet,
      decoration: BoxDecoration(
        color: c.sf,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2E191E25),
            offset: Offset(0, -8),
            blurRadius: 24,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Center(
                child: Container(
                  width: 36,
                  height: 5,
                  decoration: BoxDecoration(
                    color: c.bd,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 8, 4),
                child: Row(
                  spacing: 10,
                  children: [
                    Text(
                      pickerTitle,
                      style: ForgeText.ui(
                        17,
                        color: c.fg1,
                        weight: FontWeight.w600,
                      ).copyWith(letterSpacing: -0.01 * 17),
                    ),
                    Expanded(
                      child: scanning
                          ? Row(
                              spacing: 6,
                              children: [
                                SizedBox.square(
                                  dimension: 13,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: c.prt,
                                  ),
                                ),
                                Flexible(
                                  child: Text(
                                    scanningLabel,
                                    overflow: TextOverflow.ellipsis,
                                    style: ForgeText.ui(13, color: c.fg3),
                                  ),
                                ),
                              ],
                            )
                          : const SizedBox(),
                    ),
                    SizedBox.square(
                      dimension: 44,
                      child: IconButton(
                        key: TokenPrintKeys.pickerClose,
                        padding: EdgeInsets.zero,
                        onPressed: onClose,
                        icon: Icon(ForgeIcons.x, size: 20, color: c.fg3),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            switch (picker.status) {
              PickerStatus.bluetoothOff => const _Message(
                icon: Icons.bluetooth_disabled,
                title: bluetoothOffTitle,
                body: bluetoothOffBody,
              ),
              PickerStatus.denied => _Message(
                icon: Icons.lock_outline,
                title: bluetoothDeniedTitle,
                body: bluetoothDeniedBody,
                action: openSettingsLabel,
                onAction: onOpenSettings,
              ),
              PickerStatus.unsupported => const _Message(
                icon: Icons.lock_outline,
                title: bluetoothDeniedTitle,
                body: bluetoothDeniedBody,
              ),
              PickerStatus.notFound => _Message(
                icon: Icons.print_disabled_outlined,
                title: noPrinterFoundTitle,
                body: noPrinterFoundBody,
                action: relaunchLabel,
                onAction: onRescan,
              ),
              PickerStatus.scanning || PickerStatus.done => _devices(c),
            },
          ],
        ),
      ),
    );
  }

  Widget _devices(ForgeColors c) {
    final known = [...picker.compatible, ...picker.unsupported];
    final others = picker.others;
    BoxDecoration group() => BoxDecoration(
      color: c.sf,
      border: Border.all(color: c.hl),
      borderRadius: BorderRadius.circular(12),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          if (known.isNotEmpty)
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: group(),
              child: Column(
                children: [
                  for (final (i, d) in known.indexed) ...[
                    if (i > 0) Divider(height: 1, thickness: 1, color: c.hl),
                    PrinterDeviceRow(
                      device: d,
                      compatible: picker.compatible.contains(d),
                      onTap: () => onChoose(d),
                    ),
                  ],
                ],
              ),
            ),
          if (others.isNotEmpty)
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: group(),
              child: Column(
                children: [
                  InkWell(
                    key: TokenPrintKeys.otherDevices,
                    onTap: onToggleOthers,
                    child: SizedBox(
                      height: 48,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 16, right: 12),
                        child: Row(
                          spacing: 8,
                          children: [
                            Expanded(
                              child: Text(
                                otherDevicesLabel,
                                style: ForgeText.ui(14, color: c.fg3),
                              ),
                            ),
                            Text(
                              '(${others.length})',
                              style: ForgeText.mono(12, color: c.fg4),
                            ),
                            Icon(
                              picker.othersOpen
                                  ? Icons.expand_more
                                  : Icons.chevron_right,
                              size: 20,
                              color: c.fg4,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (picker.othersOpen)
                    for (final d in others) ...[
                      Divider(height: 1, thickness: 1, color: c.hl),
                      Opacity(
                        opacity: .5,
                        child: SizedBox(
                          height: 52,
                          child: Padding(
                            padding: const EdgeInsets.only(left: 14, right: 12),
                            child: Row(
                              spacing: 12,
                              children: [
                                SizedBox.square(
                                  dimension: 36,
                                  child: Icon(
                                    Icons.bluetooth,
                                    size: 18,
                                    color: c.fg3,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    d.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: ForgeText.mono(15, color: c.fg3),
                                  ),
                                ),
                                _Signal(rssi: d.rssi),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Ligne d'appareil (maquette rangées 6 et 10) : `min-height 64`, pastille
/// 36 ; compatible : `prbg` / `prt`, « Compatible » `ok`, chevron ; non
/// pris en charge : opacité .5, inerte.
class PrinterDeviceRow extends StatelessWidget {
  const PrinterDeviceRow({
    super.key,
    required this.device,
    required this.compatible,
    required this.onTap,
  });

  final PrinterDevice device;
  final bool compatible;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final row = ConstrainedBox(
      key: TokenPrintKeys.deviceRow(device.id),
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
        child: Row(
          spacing: 12,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: compatible ? c.prbg : c.hl,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.bluetooth,
                size: 18,
                color: compatible ? c.prt : c.fg3,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    device.name,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.mono(
                      15,
                      color: compatible ? c.fg1 : c.fg3,
                      weight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    compatible ? compatibleLabel : unsupportedModelLabel,
                    style: ForgeText.ui(13, color: compatible ? c.ok : c.fg3),
                  ),
                ],
              ),
            ),
            _Signal(rssi: device.rssi),
            if (compatible) Icon(Icons.chevron_right, size: 20, color: c.fg4),
          ],
        ),
      ),
    );
    if (!compatible) return Opacity(opacity: .5, child: row);
    return InkWell(onTap: onTap, child: row);
  }
}

/// Force du signal : trois paliers d'icône.
class _Signal extends StatelessWidget {
  const _Signal({required this.rssi});

  final int? rssi;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final r = rssi ?? -100;
    final icon = r >= -65
        ? Icons.signal_cellular_alt
        : r >= -80
        ? Icons.signal_cellular_alt_2_bar
        : Icons.signal_cellular_alt_1_bar;
    return Icon(icon, size: 18, color: c.fg3);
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
            decoration: BoxDecoration(color: c.hl, shape: BoxShape.circle),
            child: Icon(icon, size: 28, color: c.fg3),
          ),
          Text(
            title,
            textAlign: TextAlign.center,
            style: ForgeText.ui(16, color: c.fg1, weight: FontWeight.w600),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 290),
            child: Text(
              body,
              textAlign: TextAlign.center,
              style: ForgeText.ui(14, color: c.fg3, height: 1.5),
            ),
          ),
          if (action != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: MobilePrimaryButton(
                key: TokenPrintKeys.pickerAction,
                label: action,
                onPressed: onAction,
                height: 44,
                fontSize: 15,
                weight: FontWeight.w500,
              ),
            ),
        ],
      ),
    );
  }
}
