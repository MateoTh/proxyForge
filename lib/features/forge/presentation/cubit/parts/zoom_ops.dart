part of '../forge_cubit.dart';

/// Vue grande carte (FT-084) et tuiles retournées.
mixin _ZoomOps on _ForgeCubitBase {
  // --- Vue grande carte (FT-084, maquette refs/agrandir, approche 2) -------

  /// Ouvre la vue sur la tuile [key], sur la face qu'elle montre ; rien si
  /// la tuile n'est pas agrandissable.
  void openZoom(CardKey key) {
    final p = state.preview;
    final stop = p?.zoomStopFor(key);
    if (p == null || stop == null) return;
    _emitPreview(
      p.copyWith(
        zoom: ZoomSession(
          mode: ZoomMode.cards,
          card: stop,
          face: p.flipped.contains(stop) ? FaceSide.back : FaceSide.front,
        ),
      ),
    );
  }

  /// Ouvre la vue sur l'impression [variant] de la bande ouverte, sans
  /// l'appliquer.
  void openZoomPrinting(CardKey variant) {
    final p = state.preview;
    final open = p?.open;
    if (p == null || open == null) return;
    if (!p.zoomPrintings.any((v) => v.key == variant)) return;
    _emitPreview(
      p.copyWith(
        zoom: ZoomSession(
          mode: ZoomMode.printings,
          card: open,
          variant: variant,
        ),
      ),
    );
  }

  /// Ouvre la vue sur [image], l'une des vignettes MPC montrées, sans
  /// l'appliquer (FT-138).
  void openZoomMpc(MpcImage image) {
    final p = state.preview;
    final open = p?.open;
    if (p == null || open == null || !p.zoomMpcImages.contains(image)) return;
    _emitPreview(
      p.copyWith(
        zoom: ZoomSession(mode: ZoomMode.mpc, card: open, image: image.id),
      ),
    );
  }

  /// Carte (impression, image) voisine, sans boucle.
  void zoomStep(int delta) {
    final p = state.preview;
    final z = p?.zoom;
    if (p == null || z == null) return;
    switch (z.mode) {
      case ZoomMode.cards:
        final stops = p.zoomStops;
        final i = stops.indexOf(z.card) + delta;
        if (i < 0 || i >= stops.length) return;
        final next = stops[i];
        _emitPreview(
          p.copyWith(
            zoom: z.copyWith(
              card: next,
              face: p.flipped.contains(next) ? FaceSide.back : FaceSide.front,
            ),
          ),
        );
      case ZoomMode.printings:
        final stops = p.zoomPrintings;
        final i = stops.indexWhere((v) => v.key == z.variant) + delta;
        if (i < 0 || i >= stops.length) return;
        _emitPreview(
          p.copyWith(
            zoom: z.copyWith(variant: stops[i].key, face: FaceSide.front),
          ),
        );
      case ZoomMode.mpc:
        final stops = p.zoomMpcImages;
        final i = stops.indexWhere((s) => s.id == z.image) + delta;
        if (i < 0 || i >= stops.length) return;
        _emitPreview(p.copyWith(zoom: z.copyWith(image: stops[i].id)));
    }
  }

  /// Face montrée par la vue ; en mode cartes, la tuile suit.
  void zoomFace(FaceSide side) {
    final p = state.preview;
    final z = p?.zoom;
    if (p == null || z == null || z.face == side) return;
    final flipped = z.mode == ZoomMode.cards
        ? (side == FaceSide.back
              ? {...p.flipped, z.card}
              : ({...p.flipped}..remove(z.card)))
        : p.flipped;
    _emitPreview(
      p.copyWith(
        zoom: z.copyWith(face: side),
        flipped: flipped,
      ),
    );
  }

  void closeZoom() {
    final p = state.preview;
    if (p == null || p.zoom == null) return;
    _emitPreview(p.copyWith(zoom: null));
  }

  /// Retourne la tuile [key] (FT-064) ; rien pour une carte à une face.
  void toggleFace(CardKey key) {
    final p = state.preview;
    final card = p?.cardFor(key);
    if (p == null || card == null) return;
    if (!card.dfc || card.backThumbnailUrl == null) return;
    final back = !p.flipped.contains(key);
    final z = p.zoom;
    _emitPreview(
      p.copyWith(
        flipped: back ? {...p.flipped, key} : ({...p.flipped}..remove(key)),
        zoom: z != null && z.mode == ZoomMode.cards && z.card == key
            ? z.copyWith(face: back ? FaceSide.back : FaceSide.front)
            : z,
      ),
    );
  }

  /// « Utiliser cette impression » ou « Utiliser cette image » : ferme la
  /// vue, puis comme un clic sur la vignette (« Appliquer à n sur N »
  /// compris).
  void useZoomedPrinting() {
    final image = state.preview?.zoomMpc;
    if (image != null) {
      closeZoom();
      applyMpc(image);
      return;
    }
    final variant = state.preview?.zoomVariant;
    if (variant == null) return;
    closeZoom();
    selectVariant(variant);
  }

  /// « Changer d'impression » : ferme la vue et ouvre le panneau de la carte
  /// montrée.
  Future<void> changeZoomedPrinting() async {
    final key = state.preview?.zoom?.card;
    if (key == null) return;
    closeZoom();
    await openCard(key);
  }
}
