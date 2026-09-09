import 'package:equatable/equatable.dart';

import 'models/deck_entry.dart';
import 'models/related_part.dart';

/// Un jeton candidat à l'appariement (FT-023).
class PairableToken extends Equatable {
  const PairableToken({
    required this.key,
    required this.qty,
    required this.kind,
    required this.dfc,
    required this.creators,
  });

  final CardKey key;
  final int qty;
  final CardKind kind;

  /// Déjà double face (The Ring) : ne s'apparie pas.
  final bool dfc;

  /// Cartes qui créent ce jeton : deux jetons d'une même carte servent en
  /// même temps, on ne les met pas dos à dos.
  final Set<CardKey> creators;

  /// Seuls les jetons stricts à une face s'apparient ; emblèmes, donjons et
  /// aides restent simple face.
  bool get pairable => kind == CardKind.token && !dfc;

  @override
  List<Object?> get props => [key, qty, kind, dfc, creators];
}

/// `qty` exemplaires portant [front] au recto et [back] au dos (`null` :
/// simple face).
class TokenPairing extends Equatable {
  const TokenPairing({
    required this.front,
    required this.back,
    required this.qty,
  });

  final CardKey front;
  final CardKey? back;
  final int qty;

  @override
  List<Object?> get props => [front, back, qty];
}

/// Appariement des jetons (FT-023) : d'abord les [pinned] (`recto → dos`
/// imposé, `min` des quantités ; `recto → null` verrouille le recto en simple
/// face), puis, dans l'ordre, chaque jeton restant est mis dos à dos avec le
/// premier autre jeton appariable disponible sans créateur commun — jamais
/// avec lui-même. Résultat trié par le rang du recto (le jeton de rang le
/// plus bas fait le recto), les paires imposées d'abord.
List<TokenPairing> pairTokens(
  List<PairableToken> tokens, {
  Map<CardKey, CardKey?> pinned = const {},
}) {
  final index = <CardKey, int>{
    for (var i = 0; i < tokens.length; i++) tokens[i].key: i,
  };
  final rem = [for (final t in tokens) t.qty];
  final results = <(int, int, TokenPairing)>[];
  var order = 0;
  void emit(int i, CardKey? back, int qty) {
    results.add((
      i,
      order++,
      TokenPairing(front: tokens[i].key, back: back, qty: qty),
    ));
  }

  for (final MapEntry(key: front, value: back) in pinned.entries) {
    final i = index[front];
    if (i == null) continue;
    if (back == null) {
      if (rem[i] > 0) emit(i, null, rem[i]);
      rem[i] = 0;
      continue;
    }
    final j = index[back];
    if (j == null || j == i) continue;
    final n = rem[i] < rem[j] ? rem[i] : rem[j];
    if (n <= 0) continue;
    emit(i, back, n);
    rem[i] -= n;
    rem[j] -= n;
  }

  bool compatible(PairableToken a, PairableToken b) =>
      b.pairable && a.creators.intersection(b.creators).isEmpty;

  for (var i = 0; i < tokens.length; i++) {
    while (rem[i] > 0) {
      if (!tokens[i].pairable) {
        emit(i, null, rem[i]);
        rem[i] = 0;
        break;
      }
      int? partner;
      for (final j in [
        for (var j = i + 1; j < tokens.length; j++) j,
        for (var j = 0; j < i; j++) j,
      ]) {
        if (rem[j] > 0 && compatible(tokens[i], tokens[j])) {
          partner = j;
          break;
        }
      }
      if (partner == null) {
        emit(i, null, rem[i]);
        rem[i] = 0;
        break;
      }
      final n = rem[i] < rem[partner] ? rem[i] : rem[partner];
      emit(i, tokens[partner].key, n);
      rem[i] -= n;
      rem[partner] -= n;
    }
  }

  results.sort(
    (a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2),
  );
  return [for (final r in results) r.$3];
}
