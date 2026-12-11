import 'dart:typed_data';

import '../domain/deck_archive/deck_archive.dart';
import '../domain/game/game_id.dart';

/// Écrit [deck] en ZIP v1 (FT-121), sans `dart:io` (web compris).
Uint8List encodeDeckArchive(DeckArchive deck) => throw UnimplementedError();

/// Lit un ZIP reçu (FT-121) : donnée non fiable, tout est vérifié en mémoire
/// avant de rendre quoi que ce soit ; lève [DeckArchiveException] au premier
/// défaut. [games] : les jeux disponibles dans l'app. Les images rendues
/// sont réencodées en PNG (seuls les pixels passent). Fonction pure, lançable
/// dans un isolate.
DeckArchive decodeDeckArchive(
  Uint8List bytes, {
  required Set<GameId> games,
  DeckArchiveLimits limits = const DeckArchiveLimits(),
}) => throw UnimplementedError();
