import 'mpc_art.dart';

/// La notation d'un art MPC en fin de ligne de decklist (FT-138, Q9) :
/// `[mpc: <identifiant> <créateur>]` pour le recto (ou la seule face),
/// `[mpc-verso: …]` pour le verso. L'impression reste écrite devant : qui ne
/// connaît pas le suffixe retombe dessus.
final RegExp _front = _tag('mpc');
final RegExp _back = _tag('mpc-verso');

RegExp _tag(String name) => RegExp(
  r'\[\s*' + name + r'\s*:\s*([A-Za-z0-9_-]+)\s+([^\]]*[^\]\s])\s*\]',
  caseSensitive: false,
);

/// Tout suffixe MPC, même mal formé, et l'espace qui le précède.
final RegExp mpcTagWithSpace = RegExp(
  r'\s*\[\s*mpc(-verso)?\s*:[^\]]*\]',
  caseSensitive: false,
);

/// L'art du recto parmi les suffixes [tags] ; `null` sans suffixe, ou s'il
/// est mal formé. Le dernier gagne.
MpcArt? mpcFrontOf(String tags) => _read(_front, tags);

/// L'art du verso parmi les suffixes [tags].
MpcArt? mpcBackOf(String tags) => _read(_back, tags);

MpcArt? _read(RegExp tag, String tags) {
  final m = tag.allMatches(tags).lastOrNull;
  return m == null ? null : MpcArt.of(id: m[1]!, creator: m[2]!);
}

/// Les suffixes à écrire, espace compris ; vide sans art.
String mpcTags(MpcArt? front, MpcArt? back) => [
  if (front != null) ' [mpc: ${front.id} ${front.creator}]',
  if (back != null) ' [mpc-verso: ${back.id} ${back.creator}]',
].join();
