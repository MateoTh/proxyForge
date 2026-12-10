import 'package:equatable/equatable.dart';

import 'models/design.dart';

enum DesignNameError { empty, bracket, taken }

/// « Mes designs » (FT-077), pur : recherche par carte et par nom, noms
/// uniques sans casse. Les modifications rendent une nouvelle bibliothèque.
class DesignLibrary extends Equatable {
  const DesignLibrary(this.designs);

  final List<Design> designs;

  /// Nom comparable : minuscules, espaces réduits.
  static String normalize(String name) =>
      name.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

  /// Designs de la carte, du plus récent au plus ancien.
  List<Design> forCard(String? identity) {
    if (identity == null) return const [];
    return [
      for (final d in designs)
        if (d.identity == identity) d,
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Design? byName(String name) {
    final key = normalize(name);
    for (final d in designs) {
      if (normalize(d.name) == key) return d;
    }
    return null;
  }

  Design? byId(String id) {
    for (final d in designs) {
      if (d.id == id) return d;
    }
    return null;
  }

  /// [base] s'il est libre, sinon `base 2`, `base 3`…
  String uniqueName(String base) {
    if (byName(base) == null) return base;
    for (var i = 2; ; i++) {
      final candidate = '$base $i';
      if (byName(candidate) == null) return candidate;
    }
  }

  /// `null` si [name] convient ; [except] : le design qu'on renomme.
  DesignNameError? nameError(String name, {Design? except}) {
    if (name.trim().isEmpty) return DesignNameError.empty;
    if (name.contains(']') || name.contains('[')) {
      return DesignNameError.bracket;
    }
    final other = byName(name);
    if (other != null && other.id != except?.id) return DesignNameError.taken;
    return null;
  }

  /// Ajoute [design], ou remplace celui de même id.
  DesignLibrary withDesign(Design design) {
    final i = designs.indexWhere((d) => d.id == design.id);
    if (i < 0) return DesignLibrary([...designs, design]);
    return DesignLibrary([...designs]..[i] = design);
  }

  /// Remplace [old] (par son id) par [design].
  DesignLibrary replacing(Design old, Design design) =>
      DesignLibrary([for (final d in designs) d.id == old.id ? design : d]);

  DesignLibrary without(Design design) => DesignLibrary([
    for (final d in designs)
      if (d.id != design.id) d,
  ]);

  @override
  List<Object?> get props => [designs];
}
