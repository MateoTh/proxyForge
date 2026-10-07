import 'package:equatable/equatable.dart';

import '../../domain/models/token_print_prefs.dart';

/// État de l'impression thermique de jetons (FT-070 : préférences seules ;
/// recherche, série et impression viennent avec FT-071 / FT-072).
class TokenPrintState extends Equatable {
  const TokenPrintState({
    this.prefs = const TokenPrintPrefs(),
    this.prefsLoaded = false,
  });

  final TokenPrintPrefs prefs;
  final bool prefsLoaded;

  TokenPrintState copyWith({TokenPrintPrefs? prefs, bool? prefsLoaded}) =>
      TokenPrintState(
        prefs: prefs ?? this.prefs,
        prefsLoaded: prefsLoaded ?? this.prefsLoaded,
      );

  @override
  List<Object?> get props => [prefs, prefsLoaded];
}
