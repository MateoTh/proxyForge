import 'package:equatable/equatable.dart';

/// Un art et son nombre d'exemplaires (FT-122) : une ligne de decklist.
class CopyCount<T> extends Equatable {
  const CopyCount(this.art, this.qty);

  final T art;
  final int qty;

  @override
  List<Object?> get props => [art, qty];
}

/// Places des exemplaires d'une carte (FT-122) : l'art de chaque
/// exemplaire, dans l'ordre de l'éventail. Le total ne change jamais.
abstract final class CopySlots {
  static List<T> initial<T>(List<CopyCount<T>> groups) =>
      throw UnimplementedError();

  static List<T> assign<T>(List<T> slots, int index, T art) =>
      throw UnimplementedError();

  static List<T> assignAll<T>(List<T> slots, T art) =>
      throw UnimplementedError();

  static List<CopyCount<T>> lines<T>(List<T> slots) =>
      throw UnimplementedError();

  static List<CopyCount<T>> others<T>(List<T> slots, int index) =>
      throw UnimplementedError();

  static List<T> reconcile<T>(List<T> slots, List<CopyCount<T>> groups) =>
      throw UnimplementedError();
}
