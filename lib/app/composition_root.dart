import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../features/forge/data/file_picker_pickers.dart';
import '../features/forge/data/http_scryfall_gateway.dart';
import '../features/forge/data/io_file_probe.dart';
import '../features/forge/data/process_file_revealer.dart';
import '../features/forge/data/provisional/unavailable_cache_inspector.dart';
import '../features/forge/data/provisional/unavailable_pipeline.dart';
import '../features/forge/domain/face_extractor.dart';
import '../features/forge/domain/models/forge_settings.dart';
import '../features/forge/domain/models/host_os.dart';
import '../features/forge/domain/scryfall_resolver.dart';
import '../features/forge/domain/upscayl_resolver.dart';
import '../features/forge/presentation/cubit/forge_cubit.dart';

/// Câblage des ports. Les implémentations `provisional/` restantes sont des
/// dettes tracées dans FT-002, remplacées par FT-004 et FT-007.
Future<ForgeCubit> buildForgeCubit() async {
  final documents = await getApplicationDocumentsDirectory();
  return ForgeCubit(
    pipeline: UnavailablePipeline(
      resolver: ScryfallResolver(
        gateway: HttpScryfallGateway(client: http.Client()),
        faces: const FaceExtractor(),
      ),
    ),
    upscaylLocator: UpscaylResolver(
      probe: const IoFileProbe(),
      os: _hostOs(),
      environment: Platform.environment,
    ),
    cacheInspector: const UnavailableCacheInspector(),
    fileRevealer: ProcessFileRevealer(platform: defaultTargetPlatform),
    decklistPicker: const FilePickerDecklistPicker(),
    pathPicker: const FilePickerPathPicker(),
    initialSettings: ForgeSettings(
      outputDir: p.join(documents.path, 'proxyforge'),
    ),
  );
}

HostOs _hostOs() {
  if (Platform.isWindows) return HostOs.windows;
  if (Platform.isMacOS) return HostOs.macos;
  return HostOs.linux;
}
