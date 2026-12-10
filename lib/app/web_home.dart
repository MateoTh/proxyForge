import 'package:flutter/widgets.dart';

import '../features/forge/data/web/virtual_files.dart';
import '../features/forge/data/web/web_page_renderer.dart';
import '../features/forge/presentation/forge_page.dart';
import '../features/forge/presentation/mobile/mobile_forge_page.dart';
import '../features/forge/presentation/web/web_formats.dart'
    show windowsDownloadUrl;
import '../features/forge/presentation/widgets/design_tiles.dart';
import 'web_drop_resolver.dart';
import 'web_layout_switch.dart';
import 'web_thumbnail.dart';

/// Accueil du web : page desktop d'EN-005 en largeur, écrans mobiles en
/// fenêtre étroite (FT-086), sans Accueil ni impression thermique.
Widget webHome(VirtualFiles files, {bool Function(String url)? openUrl}) {
  final thumbnail = webThumbnail(files);
  return WebLayoutSwitch(
    wide: DroppedFileScope(
      resolve: webDropResolver(files),
      child: ForgePage(
        isWeb: true,
        thumbnailImage: thumbnail,
        // FT-110 : « Version Windows » dans un nouvel onglet.
        onWindowsDownload: openUrl == null
            ? null
            : () => openUrl(windowsDownloadUrl),
      ),
    ),
    narrow: MobileForgePage(
      thumbnailImage: thumbnail,
      pageRenderer: WebPageRenderer(files),
      isWeb: true,
    ),
  );
}
