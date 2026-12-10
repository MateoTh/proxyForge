import 'package:flutter/painting.dart';

import '../../domain/game/game_id.dart';

/// Les teintes d'accent d'un jeu (FT-114, EN-007 ; maquette
/// `refs/multi-jeux/maquette` § 5). En sombre, le texte d'accent et les
/// traits prennent l'accent ; en clair, une teinte plus foncée. Les fonds
/// teintés sont dérivés (absents de la maquette).
class GameAccent {
  const GameAccent({
    required this.dark,
    required this.light,
    required this.lightText,
    required this.darkBackground,
    required this.lightBackground,
  });

  final Color dark;
  final Color light;
  final Color lightText;
  final Color darkBackground;
  final Color lightBackground;
}

/// `null` : Magic, qui garde l'accent Forge du thème.
GameAccent? gameAccent(GameId game) => switch (game) {
  GameId.magic => null,
  GameId.pokemon => const GameAccent(
    dark: Color(0xFF5AA9FF),
    light: Color(0xFF3B7BFF),
    lightText: Color(0xFF1F55C8),
    darkBackground: Color(0xFF0F2238),
    lightBackground: Color(0xFFDDE7FF),
  ),
  GameId.lorcana => const GameAccent(
    dark: Color(0xFF3FD6C6),
    light: Color(0xFF3FD6C6),
    lightText: Color(0xFF0B6F66),
    darkBackground: Color(0xFF0C2B28),
    lightBackground: Color(0xFFD6F5F1),
  ),
  GameId.onePiece => const GameAccent(
    dark: Color(0xFFFF5A4D),
    light: Color(0xFFFF5A4D),
    lightText: Color(0xFFB3261E),
    darkBackground: Color(0xFF38140F),
    lightBackground: Color(0xFFFFE0DC),
  ),
  GameId.yugioh => const GameAccent(
    dark: Color(0xFFB58CFF),
    light: Color(0xFFB58CFF),
    lightText: Color(0xFF6B3FC4),
    darkBackground: Color(0xFF251C38),
    lightBackground: Color(0xFFEDE3FF),
  ),
  GameId.riftbound => const GameAccent(
    dark: Color(0xFFFF7AC0),
    light: Color(0xFFFF7AC0),
    lightText: Color(0xFFB0246E),
    darkBackground: Color(0xFF381A2A),
    lightBackground: Color(0xFFFFE1F0),
  ),
};
