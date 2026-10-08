import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/forge/domain/ports/page_renderer.dart';
import '../features/forge/presentation/cubit/forge_cubit.dart';
import '../features/forge/presentation/cubit/forge_state.dart';
import '../features/forge/presentation/mobile/mobile_forge_page.dart';
import '../features/forge/presentation/theme/forge_colors.dart';
import '../features/forge/presentation/widgets/card_tile.dart'
    show ThumbnailImage;
import '../features/token_print/presentation/cubit/token_print_cubit.dart';
import '../features/token_print/presentation/cubit/token_print_state.dart';
import '../features/token_print/presentation/mobile/screens/mobile_welcome_screen.dart';
import '../features/token_print/presentation/mobile/token_print_page.dart';

/// Section de l'app mobile ouverte depuis l'Accueil (FT-070).
enum MobileSection { home, deck, tokens }

/// Racine mobile (FT-070) : l'Accueil oriente vers la decklist
/// (`MobileForgePage`, inchangée hormis le retour du Repos) ou vers les
/// jetons thermiques. Les Réglages ouverts depuis l'Accueil sont ceux de
/// la forge ; leur fermeture rend l'Accueil.
class MobileShellPage extends StatefulWidget {
  const MobileShellPage({
    super.key,
    this.pageRenderer,
    this.thumbnailImage = _networkThumbnail,
  });

  final PageRenderer? pageRenderer;

  /// Illustrations Scryfall des jetons (FT-071) ; injectable pour les tests.
  final ThumbnailImage thumbnailImage;

  static ImageProvider _networkThumbnail(Uri url) =>
      NetworkImage(url.toString());

  @override
  State<MobileShellPage> createState() => _MobileShellPageState();
}

class _MobileShellPageState extends State<MobileShellPage> {
  var _section = MobileSection.home;

  void _go(MobileSection section) => setState(() => _section = section);

  /// Le retour système revient à l'Accueil depuis le Repos (et l'erreur
  /// bloquante, même écran) ou les jetons — après avoir fermé aperçu, bande
  /// ou recherche (FT-071) ; ailleurs, comportement actuel.
  bool _backGoesHome(ForgeState forge) => switch (_section) {
    MobileSection.home => false,
    MobileSection.tokens => true,
    MobileSection.deck =>
      !forge.settingsOpen &&
          (forge.phase == ForgePhase.idle || forge.phase == ForgePhase.failed),
  };

  @override
  Widget build(BuildContext context) {
    final forge = context.watch<ForgeCubit>().state;
    final goesHome = _backGoesHome(forge);
    return PopScope(
      canPop: !goesHome,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || !goesHome) return;
        if (_section == MobileSection.tokens &&
            context.read<TokenPrintCubit>().back()) {
          return;
        }
        _go(MobileSection.home);
      },
      child: switch (_section) {
        MobileSection.home when !forge.settingsOpen => _home(context),
        MobileSection.home || MobileSection.deck => MobileForgePage(
          pageRenderer: widget.pageRenderer,
          onHome: _section == MobileSection.deck
              ? () => _go(MobileSection.home)
              : null,
        ),
        MobileSection.tokens => TokenPrintPage(
          thumbnailImage: widget.thumbnailImage,
          onHome: () => _go(MobileSection.home),
        ),
      },
    );
  }

  Widget _home(BuildContext context) {
    final c = ForgeColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<TokenPrintCubit, TokenPrintState>(
          builder: (context, state) => MobileWelcomeScreen(
            printer: state.prefs.printer,
            onDeck: () => _go(MobileSection.deck),
            onTokens: () {
              _go(MobileSection.tokens);
              // FT-072 : reconnecte l'imprimante associée.
              unawaited(context.read<TokenPrintCubit>().enterTokens());
            },
            onSettings: context.read<ForgeCubit>().openSettings,
          ),
        ),
      ),
    );
  }
}
