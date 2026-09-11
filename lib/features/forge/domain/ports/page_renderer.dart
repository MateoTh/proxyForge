import 'dart:typed_data';

import '../models/print_plan.dart';

/// Port : rend une page d'un `PrintPlan` en image (PNG) de [widthPx] de
/// large, hauteur au ratio du papier (FT-046, vignettes mobiles). Ce que
/// l'utilisateur voit est composé depuis le même plan que le PDF écrit.
abstract interface class PageRenderer {
  Future<Uint8List> render(PrintPlan plan, int page, {required int widthPx});
}
