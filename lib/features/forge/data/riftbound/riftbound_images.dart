import 'riftbound_catalog.dart';

/// D'où viennent les images d'une carte Riftbound (FT-119 AC-6, AC-9) : le
/// CDN de Riot sur desktop et mobile, celui de DotGG sur le web (le CDN de
/// Riot n'a pas d'en-tête CORS).
sealed class RiftboundImages {
  const RiftboundImages();

  /// Images officielles (`cmsassets.rgpub.io`).
  static const RiftboundImages riot = _RiotImages();

  /// Images DotGG (`static.dotgg.gg`), lisibles par un navigateur.
  static const RiftboundImages dotgg = _DotggImages();

  /// Source et hôte cités quand une image ne se télécharge pas.
  String get sourceName;
  String get sourceHost;

  /// Image d'impression, toujours en portrait ; `null` : la source ne l'a
  /// pas.
  Uri? print(RiftboundCard card);

  /// Vignette de l'Aperçu et de l'agrandissement, dans le même sens.
  Uri? thumbnail(RiftboundCard card);
}

/// `…/game_data_live/<fichier>.png`, sans `accountingTag`. Une image plus
/// large que haute (Battlefield) est demandée tournée d'un quart de tour,
/// bas de la carte à droite (`or=270`) ; la vignette est la même image en
/// WebP (`fm=webp`). `w=` recadre avec `or=` : jamais combinés.
final class _RiotImages extends RiftboundImages {
  const _RiotImages();

  static const String _base =
      'https://cmsassets.rgpub.io/sanity/images/dsfx7636/game_data_live/';

  @override
  String get sourceName => 'Riot Games';

  @override
  String get sourceHost => 'cmsassets.rgpub.io';

  @override
  Uri print(RiftboundCard card) =>
      Uri.parse('$_base${card.image}${card.landscape ? '?or=270' : ''}');

  @override
  Uri thumbnail(RiftboundCard card) => Uri.parse(
    '$_base${card.image}?${card.landscape ? 'or=270&' : ''}fm=webp',
  );
}

/// `…/riftbound/cards/<fichier>.webp` : 744 × 1039, Battlefields déjà
/// tournés. Le nom du fichier vient du catalogue (casse irrégulière).
final class _DotggImages extends RiftboundImages {
  const _DotggImages();

  static const String _base = 'https://static.dotgg.gg/riftbound/cards/';

  @override
  String get sourceName => 'DotGG';

  @override
  String get sourceHost => 'static.dotgg.gg';

  @override
  Uri? print(RiftboundCard card) =>
      card.dotgg == null ? null : Uri.parse('$_base${card.dotgg}');

  @override
  Uri? thumbnail(RiftboundCard card) => print(card);
}
