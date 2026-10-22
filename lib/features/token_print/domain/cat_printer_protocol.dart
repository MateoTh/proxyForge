import 'dart:typed_data';

import 'models/mono_bitmap.dart';
import 'models/thermal_settings.dart';

/// Signal de contrôle de flux notifié par l'imprimante (commande `AE`).
enum FlowSignal { pause, resume }

/// Protocole « cat printer » (familles GB / MX), décodé par la communauté —
/// voir `refs/impression-thermique/PROTOCOLE.md`. Trame :
/// `51 78 cmd 00 len_lo len_hi data… crc8(data) FF`.
abstract final class CatPrinterProtocol {
  static const int printWidth = 384;
  static const int bytesPerRow = printWidth ~/ 8;

  /// Une trame `A2` : 6 octets d'en-tête, la ligne, CRC et fin (FT-072).
  static const int rowFrameLength = 8 + bytesPerRow;

  /// Préparation avant la première ligne (A3, A4, BD, AF, BE, A9, A6) ;
  /// constante, l'énergie tenant toujours sur deux octets.
  static const int headerLength = 9 + 9 + 9 + 10 + 9 + 9 + 19;

  static const String serviceUuid = '0000ae30-0000-1000-8000-00805f9b34fb';
  static const String writeUuid = '0000ae01-0000-1000-8000-00805f9b34fb';
  static const String notifyUuid = '0000ae02-0000-1000-8000-00805f9b34fb';

  /// Variante `af30` / `af01` / `af02`, vue sur le PD01 reçu le 2026-10-22.
  static const String altServiceUuid = '0000af30-0000-1000-8000-00805f9b34fb';
  static const String altWriteUuid = '0000af01-0000-1000-8000-00805f9b34fb';
  static const String altNotifyUuid = '0000af02-0000-1000-8000-00805f9b34fb';

  /// Services annoncés par la famille, dans l'ordre de préférence.
  static const List<String> serviceUuids = [serviceUuid, altServiceUuid];

  static const int _feed = 0xA1;
  static const int _bitmapRow = 0xA2;
  static const int _deviceState = 0xA3;
  static const int _quality = 0xA4;
  static const int _lattice = 0xA6;
  static const int _apply = 0xA9;
  static const int _flowControl = 0xAE;
  static const int _energy = 0xAF;
  static const int _speed = 0xBD;
  static const int _mode = 0xBE;

  static const List<int> _latticeStart = [
    0xAA, 0x55, 0x17, 0x38, 0x44, 0x5F, 0x5F, 0x5F, 0x44, 0x38, 0x2C, //
  ];
  static const List<int> _latticeEnd = [
    0xAA, 0x55, 0x17, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x17, //
  ];

  /// CRC-8, polynôme `0x07`, valeur initiale 0, sans réflexion.
  static int crc8(List<int> data) {
    var crc = 0;
    for (final byte in data) {
      crc ^= byte & 0xFF;
      for (var i = 0; i < 8; i++) {
        crc = (crc & 0x80) != 0
            ? ((crc << 1) ^ 0x07) & 0xFF
            : (crc << 1) & 0xFF;
      }
    }
    return crc;
  }

  static Uint8List frame(int command, List<int> data) => Uint8List.fromList([
    0x51,
    0x78,
    command,
    0x00,
    data.length & 0xFF,
    data.length >> 8,
    ...data,
    crc8(data),
    0xFF,
  ]);

  static Uint8List feed(int dots) => frame(_feed, _le16(dots));

  /// Le ticket complet : préparation, une ligne `A2` par rangée de points,
  /// fin, avance pour déchirer.
  static Uint8List encode(
    MonoBitmap bitmap, [
    ThermalSettings settings = const ThermalSettings(),
  ]) {
    if (bitmap.width != printWidth) {
      throw ArgumentError.value(
        bitmap.width,
        'bitmap.width',
        'must be $printWidth',
      );
    }
    final out = BytesBuilder(copy: false)..add(_header(settings));
    final row = Uint8List(bytesPerRow);
    for (var y = 0; y < bitmap.height; y++) {
      row.fillRange(0, bytesPerRow, 0);
      for (var x = 0; x < printWidth; x++) {
        if (bitmap.isBlack(x, y)) row[x >> 3] |= 1 << (x & 7);
      }
      out.add(frame(_bitmapRow, row));
    }
    out.add(abortTail(settings));
    return out.takeBytes();
  }

  /// Fin d'impression (treillis fin, vitesse d'avance, avance, état) :
  /// la queue de [encode], envoyée seule après une annulation (FT-072).
  static Uint8List abortTail([
    ThermalSettings settings = const ThermalSettings(),
  ]) =>
      (BytesBuilder(copy: false)
            ..add(frame(_lattice, _latticeEnd))
            ..add(frame(_speed, const [0x08]))
            ..add(feed(settings.feedAfter))
            ..add(frame(_deviceState, const [0x00])))
          .takeBytes();

  static Uint8List _header(ThermalSettings settings) {
    final out = BytesBuilder(copy: false)
      ..add(frame(_deviceState, const [0x00]))
      ..add(frame(_quality, const [0x32]))
      ..add(frame(_speed, const [0x20]))
      ..add(frame(_energy, _le16(settings.density.energy)))
      ..add(frame(_mode, const [0x01]))
      ..add(frame(_apply, const [0x00]))
      ..add(frame(_lattice, _latticeStart));
    return out.takeBytes();
  }

  /// Pause / reprise si [notification] est une trame `AE` à un octet ;
  /// `null` sinon.
  static FlowSignal? flowSignal(List<int> notification) {
    if (notification.length < 9 ||
        notification[0] != 0x51 ||
        notification[1] != 0x78 ||
        notification[2] != _flowControl) {
      return null;
    }
    return switch (notification[6]) {
      0x10 => FlowSignal.pause,
      0x00 => FlowSignal.resume,
      _ => null,
    };
  }

  static List<int> _le16(int value) => [value & 0xFF, (value >> 8) & 0xFF];
}
