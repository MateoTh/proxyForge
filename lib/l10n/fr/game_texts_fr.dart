// FT-130 : les phrases françaises des jeux, déplacées telles quelles depuis
// features/forge/presentation/game_copy.dart et games/*.dart (I1).

abstract final class GameTextsFr {
  static const String oneCardPerLine = 'Une carte par ligne.';

  // --- Magic --------------------------------------------------------------
  static const String magicFormatHelp =
      'Une carte par ligne : quantité, nom, (SET) et numéro.';
  static const String magicTrademark =
      "Magic: The Gathering est une marque de Wizards of the Coast ; "
      "proxyforge n'y est pas affilié.";

  // --- Pokémon ------------------------------------------------------------
  static const String pokemonFormatHelp =
      'Une carte par ligne : quantité, nom, extension, numéro. L’export de '
      'Pokémon TCG Live se colle tel quel.';
  static const String pokemonTrademark =
      'Pokémon est une marque de The Pokémon Company, Nintendo, Creatures '
      "Inc. et GAME FREAK inc. ; proxyforge n'y est pas affilié.";

  // --- Lorcana ------------------------------------------------------------
  static const String lorcanaFormatHelp =
      'Une carte par ligne : quantité, nom et version. L’export de '
      'dreamborn.ink se colle tel quel.';
  static const String lorcanaTrademark =
      'Disney Lorcana est une marque de Disney, éditée par Ravensburger ; '
      "proxyforge n'y est ni affilié ni approuvé.";

  // --- Yu-Gi-Oh! ----------------------------------------------------------
  static const String yugiohFormatHelp =
      'Une carte par ligne : quantité et nom. Un fichier .ydk ou un lien '
      'ydke:// se colle tel quel.';
  static const String yugiohFormatHelpShort =
      'Une carte par ligne, ou un .ydk.';
  static const String yugiohTrademark =
      'Yu-Gi-Oh! est une marque de Konami Digital Entertainment et de '
      'Shueisha ; © Studio Dice/SHUEISHA, TV TOKYO, KONAMI. proxyforge n\'y '
      'est pas affilié.';

  // --- Riftbound ----------------------------------------------------------
  static const String riftboundFormatHelp =
      'Une carte par ligne : quantité et nom. L’export « Text list » de '
      'Piltover Archive se colle tel quel.';

  // --- One Piece (textes provisoires de EN-007, FT-117 les remplace) -------
  static const String onePieceSource = 'la source';
  static const String onePieceTrademark =
      "One Piece Card Game est une marque de Bandai ; proxyforge n'y est pas affilié.";
}
