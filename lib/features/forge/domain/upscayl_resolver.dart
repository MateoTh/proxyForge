import 'bundled_engine.dart';
import 'models/host_os.dart';
import 'models/upscayl_status.dart';
import 'ports/file_probe.dart';
import 'ports/upscayl_locator.dart';

/// Détection du moteur d'upscale, pure : le moteur **embarqué** d'abord
/// (FT-031), puis Upscayl installé aux chemins candidats par OS, puis le
/// `PATH` ; ou résout un override (`.app` ou binaire), qui l'emporte sur
/// tout. Transposition étendue de `find_upscayl` du script (FT-005).
class UpscaylResolver implements UpscaylLocator {
  const UpscaylResolver({
    required this.probe,
    required this.os,
    required this.environment,
    this.bundled,
  });

  final FileProbe probe;
  final HostOs os;
  final Map<String, String> environment;

  /// Moteur livré avec l'application ; `null` hors bundle.
  final EngineLocation? bundled;

  /// Sous-chemins du binaire dans un paquet macOS, du plus courant au plus
  /// ancien.
  static const List<String> _macBundleBinaries = [
    'Contents/Resources/bin/upscayl-bin',
    'Contents/Resources/app.asar.unpacked/resources/mac/bin/upscayl-bin',
  ];

  static const List<String> _pathBinaries = [
    'upscayl-bin',
    'realesrgan-ncnn-vulkan',
  ];

  String get _sep => os == HostOs.windows ? r'\' : '/';

  @override
  Future<UpscaylStatus> detect({String? override}) async {
    final candidates = override == null
        ? _autoCandidates()
        : _overrideCandidates(override);
    for (final c in candidates) {
      if (!await probe.exists(c.binaryPath)) continue;
      for (final modelsDir in c.modelsDirs) {
        if (!await probe.exists(modelsDir)) continue;
        return UpscaylDetected(
          path: c.displayPath,
          binaryPath: c.binaryPath,
          modelsDir: modelsDir,
          models: await _models(modelsDir),
          bundled: c.bundled,
        );
      }
    }
    return const UpscaylMissing();
  }

  Future<List<String>> _models(String dir) async {
    const ext = '.param';
    final names = [
      for (final f in await probe.listFiles(dir))
        if (f.endsWith(ext)) f.substring(0, f.length - ext.length),
    ]..sort();
    return names;
  }

  List<_Candidate> _autoCandidates() => [
    if (bundled case final b?)
      _Candidate(
        displayPath: b.binaryPath,
        binaryPath: b.binaryPath,
        modelsDirs: [b.modelsDir],
        bundled: true,
      ),
    ..._installCandidates(),
    ..._pathCandidates(),
  ];

  List<_Candidate> _installCandidates() {
    switch (os) {
      case HostOs.macos:
        final home = environment['HOME'];
        final apps = [
          '/Applications/Upscayl.app',
          if (home != null) '$home/Applications/Upscayl.app',
        ];
        return [for (final app in apps) ..._bundleCandidates(app)];
      case HostOs.windows:
        final local = environment['LOCALAPPDATA'];
        final roots = [
          environment['PROGRAMFILES'] ?? r'C:\Program Files',
          if (local != null) _join([local, 'Programs']),
        ];
        return [
          for (final root in roots)
            _fromBinary(
              display: _join([root, 'Upscayl']),
              binary: _join([
                root,
                'Upscayl',
                'resources',
                'bin',
                'upscayl-bin.exe',
              ]),
            ),
        ];
      case HostOs.linux:
        return const [];
    }
  }

  List<_Candidate> _bundleCandidates(String app) => [
    for (final sub in _macBundleBinaries)
      _fromBinary(display: app, binary: '$app/$sub'),
  ];

  /// Règle du script : `models` est frère du dossier `bin`.
  _Candidate _fromBinary({required String display, required String binary}) =>
      _Candidate(
        displayPath: display,
        binaryPath: binary,
        modelsDirs: [
          _join([_parent(_parent(binary)), 'models']),
        ],
      );

  List<_Candidate> _pathCandidates() {
    final path = environment['PATH'];
    if (path == null || path.isEmpty) return const [];
    final dirs = path.split(os == HostOs.windows ? ';' : ':');
    final suffix = os == HostOs.windows ? '.exe' : '';
    return [
      for (final dir in dirs)
        if (dir.isNotEmpty)
          for (final name in _pathBinaries)
            _Candidate(
              displayPath: _join([dir, '$name$suffix']),
              binaryPath: _join([dir, '$name$suffix']),
              modelsDirs: [
                _join([dir, 'models']),
              ],
            ),
    ];
  }

  List<_Candidate> _overrideCandidates(String override) {
    if (override.toLowerCase().endsWith('.app')) {
      return _bundleCandidates(override);
    }
    return [
      _Candidate(
        displayPath: override,
        binaryPath: override,
        modelsDirs: [
          _join([_parent(_parent(override)), 'models']),
          _join([_parent(override), 'models']),
        ],
      ),
    ];
  }

  String _join(List<String> parts) => parts.join(_sep);

  String _parent(String path) {
    final i = path.lastIndexOf(_sep);
    return i <= 0 ? path : path.substring(0, i);
  }
}

class _Candidate {
  const _Candidate({
    required this.displayPath,
    required this.binaryPath,
    required this.modelsDirs,
    this.bundled = false,
  });

  final String displayPath;
  final String binaryPath;
  final bool bundled;

  /// Dossiers `models` à essayer dans l'ordre.
  final List<String> modelsDirs;
}
