import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/forge/domain/ports/page_renderer.dart';
import '../features/forge/presentation/cubit/forge_cubit.dart';
import '../features/forge/presentation/cubit/forge_state.dart';
import '../features/forge/presentation/mobile/mobile_forge_page.dart';
import '../features/forge/presentation/mobile/widgets/mobile_top_bar.dart';
import '../features/forge/presentation/theme/forge_colors.dart';
import '../features/token_print/presentation/cubit/token_print_cubit.dart';
import '../features/token_print/presentation/cubit/token_print_state.dart';
import '../features/token_print/presentation/mobile/screens/mobile_welcome_screen.dart';
import '../features/token_print/presentation/mobile/token_print_formats.dart';
import '../features/token_print/presentation/mobile/token_print_keys.dart';

/// Section de l'app mobile ouverte depuis l'Accueil (FT-070).
enum MobileSection { home, deck, tokens }

/// Racine mobile (FT-070) : l'Accueil oriente vers la decklist
/// (`MobileForgePage`, inchangée hormis le retour du Repos) ou vers les
/// jetons thermiques. Les Réglages ouverts depuis l'Accueil sont ceux de
/// la forge ; leur fermeture rend l'Accueil.
class MobileShellPage extends StatefulWidget {
  const MobileShellPage({super.key, this.pageRenderer});

  final PageRenderer? pageRenderer;

  @override
  State<MobileShellPage> createState() => _MobileShellPageState();
}

class _MobileShellPageState extends State<MobileShellPage> {
  var _section = MobileSection.home;

  void _go(MobileSection section) => setState(() => _section = section);

  /// Le retour système revient à l'Accueil depuis le Repos (et l'erreur
  /// bloquante, même écran) ou la coquille ; ailleurs, comportement actuel.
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
        if (!didPop && goesHome) _go(MobileSection.home);
      },
      child: switch (_section) {
        MobileSection.home when !forge.settingsOpen => _home(context),
        MobileSection.home || MobileSection.deck => MobileForgePage(
          pageRenderer: widget.pageRenderer,
          onHome: _section == MobileSection.deck
              ? () => _go(MobileSection.home)
              : null,
        ),
        MobileSection.tokens => _TokensShell(
          onBack: () => _go(MobileSection.home),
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
            onTokens: () => _go(MobileSection.tokens),
            onSettings: context.read<ForgeCubit>().openSettings,
          ),
        ),
      ),
    );
  }
}

/// Coquille **technique** de « Jetons thermiques » (FT-070) : barre seule,
/// remplacée par l'écran de FT-071.
class _TokensShell extends StatelessWidget {
  const _TokensShell({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Scaffold(
      key: TokenPrintKeys.tokensShell,
      backgroundColor: c.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            MobileTopBar(
              onSettings: null,
              onBack: onBack,
              title: tokensFlowTitle,
              showSettings: false,
            ),
          ],
        ),
      ),
    );
  }
}
