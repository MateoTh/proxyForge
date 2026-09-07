import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../features/forge/data/file_picker_pickers.dart';
import '../features/forge/data/process_file_revealer.dart';
import '../features/forge/data/provisional/unavailable_cache_inspector.dart';
import '../features/forge/data/provisional/unavailable_pipeline.dart';
import '../features/forge/data/provisional/unavailable_upscayl_locator.dart';
import '../features/forge/domain/models/forge_settings.dart';
import '../features/forge/presentation/cubit/forge_cubit.dart';

/// Câblage des ports. Les implémentations `provisional/` sont des dettes
/// tracées dans FT-002, remplacées par FT-004, FT-005 et FT-007.
Future<ForgeCubit> buildForgeCubit() async {
  final documents = await getApplicationDocumentsDirectory();
  return ForgeCubit(
    pipeline: const UnavailablePipeline(),
    upscaylLocator: const UnavailableUpscaylLocator(),
    cacheInspector: const UnavailableCacheInspector(),
    fileRevealer: ProcessFileRevealer(platform: defaultTargetPlatform),
    decklistPicker: const FilePickerDecklistPicker(),
    pathPicker: const FilePickerPathPicker(),
    initialSettings: ForgeSettings(
      outputDir: p.join(documents.path, 'proxyforge'),
    ),
  );
}
