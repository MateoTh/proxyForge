import 'package:flutter/widgets.dart';

export '../../../l10n/fr/update_formats_fr.dart';

// FT-130 : le français du bandeau est dans lib/l10n (I1).

/// Clés du bandeau de mise à jour (FT-115).
abstract final class UpdateKeys {
  static const banner = Key('update.banner');
  static const notice = Key('update.notice');
  static const dismiss = Key('update.dismiss');
}
