import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/ports/token_print_prefs_store.dart';
import 'token_print_state.dart';

/// Cubit de l'impression thermique de jetons (mobile).
class TokenPrintCubit extends Cubit<TokenPrintState> {
  TokenPrintCubit({required this.prefsStore}) : super(const TokenPrintState());

  final TokenPrintPrefsStore prefsStore;

  /// Charge les préférences persistées (FT-070).
  Future<void> start() async {
    final prefs = await prefsStore.load();
    emit(state.copyWith(prefs: prefs, prefsLoaded: true));
  }
}
