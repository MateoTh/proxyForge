import '../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

import '../../domain/game/game_id.dart';
import '../game_copy.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_shadow.dart';
import '../theme/forge_text.dart';
import 'game_scope.dart';

/// Titre de l'accueil (FT-114, maquette A1–A5) : « Vos proxies / *Jeu* ⌄, /
/// prêts à imprimer. », toujours sur trois lignes, la dernière en texte
/// d'accent. Le nom du jeu est le sélecteur : souligné, suivi d'un chevron,
/// il ouvre sous lui la liste des jeux (une ligne de 44 par jeu, pastille
/// de sa couleur, jeu courant inversé et coché). Un seul jeu : ni chevron ni
/// liste. Le jeu et la liste viennent de [GameScope].
///
/// FT-120 : un espace de [lineGap] × le corps sépare les lignes ;
/// l'interligne de 0,92 ne change pas, mais les jambages (« p », « g ») et
/// les accents (« é ») ne se touchent plus d'une ligne à l'autre.
class GameTitle extends StatelessWidget {
  const GameTitle({super.key, required this.size, this.listWidth = 260});

  /// Corps du titre (84 desktop et web large, 44 téléphone).
  final double size;

  /// 260 ; 240 sur téléphone.
  final double listWidth;

  /// FT-120 : espace entre deux lignes, en fraction du corps.
  static const double lineGap = .16;

  static const Key pickerKey = Key('forge.gameTitle.picker');

  static Key optionKey(GameId id) => Key('forge.gameTitle.option.${id.name}');

  /// AC-10 : la bulle du premier lancement.
  static const Key introKey = Key('forge.gameTitle.intro');

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final scope = GameScope.maybeOf(context);
    final game = scope?.game ?? GameId.magic;
    final games = scope?.games ?? const [GameId.magic];
    final onSelect = scope?.onSelect;
    final style = ForgeText.display(size, color: c.fg1).copyWith(height: .92);
    final name = gameCopy(game).name;
    final pickable = onSelect != null && games.length > 1;
    return Semantics(
      header: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        // Arrondi au pixel : 13 à 84, 7 à 44 ; les lignes restent nettes.
        spacing: (size * lineGap).roundToDouble(),
        children: [
          Text(AppStrings.of(context).gameTitleLead, style: style),
          // Jamais de débordement : le nom long d'un jeu, dans une fenêtre
          // étroite, se réduit plutôt que de couper.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (pickable)
                  _IntroAnchor(
                    show: scope?.showIntro ?? false,
                    onDismiss: scope?.onDismissIntro,
                    child: _Picker(
                      game: game,
                      games: games,
                      onSelect: onSelect,
                      style: style,
                      listWidth: listWidth,
                    ),
                  )
                else
                  Text(name, style: style),
                Text(',', style: style),
              ],
            ),
          ),
          Text(
            AppStrings.of(context).gameTitleAccent,
            style: style.copyWith(color: c.prt),
          ),
        ],
      ),
    );
  }
}

class _Picker extends StatelessWidget {
  const _Picker({
    required this.game,
    required this.games,
    required this.onSelect,
    required this.style,
    required this.listWidth,
  });

  final GameId game;
  final List<GameId> games;
  final ValueChanged<GameId> onSelect;
  final TextStyle style;
  final double listWidth;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final size = style.fontSize ?? 44;
    return MenuAnchor(
      alignmentOffset: const Offset(0, 4),
      style: MenuStyle(
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        backgroundColor: WidgetStatePropertyAll(c.sf),
        side: WidgetStatePropertyAll(BorderSide(color: c.fg1)),
        shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
        elevation: const WidgetStatePropertyAll(0),
      ),
      menuChildren: [
        for (final id in games)
          _Option(
            id: id,
            current: id == game,
            width: listWidth,
            onTap: () => onSelect(id),
          ),
      ],
      // Son propre nœud : le bouton n'est pas fondu dans le titre.
      builder: (context, controller, _) => Semantics(
        container: true,
        button: true,
        label: AppStrings.of(context).gamePickerLabel(game),
        excludeSemantics: true,
        child: InkWell(
          key: GameTitle.pickerKey,
          onTap: () =>
              controller.isOpen ? controller.close() : controller.open(),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                gameCopy(game).name,
                style: style.copyWith(
                  decoration: TextDecoration.underline,
                  decorationThickness: 1,
                ),
              ),
              Padding(
                padding: EdgeInsets.only(bottom: size * .12),
                child: Icon(
                  ForgeIcons.chevDown,
                  size: size * .42,
                  color: c.fg1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.id,
    required this.current,
    required this.width,
    required this.onTap,
  });

  final GameId id;
  final bool current;
  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final brightness = Theme.of(context).brightness;
    final fg = current ? c.bg : c.fg1;
    return MenuItemButton(
      key: GameTitle.optionKey(id),
      onPressed: onTap,
      style: ButtonStyle(
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 14),
        ),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.standard,
        minimumSize: WidgetStatePropertyAll(Size(width, 44)),
        maximumSize: WidgetStatePropertyAll(Size(width, 44)),
        shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => current
              ? c.fg1
              : s.contains(WidgetState.hovered) ||
                    s.contains(WidgetState.focused)
              ? c.hl
              : c.sf,
        ),
      ),
      leadingIcon: SizedBox.square(
        dimension: 12,
        child: ColoredBox(color: ForgeColors.forGame(brightness, id).pr),
      ),
      trailingIcon: current
          ? Icon(ForgeIcons.check, size: 16, color: fg)
          : null,
      child: Text(
        gameCopy(id).name,
        style: ForgeText.ui(16, color: fg, weight: FontWeight.w700),
      ),
    );
  }
}

/// AC-10 (maquette K14, K15) : bulle inversée de 300 sous le sélecteur, flèche
/// à 22 du bord, posée au-dessus de la page (rien ne bouge dessous), une
/// seule fois. Sur un écran étroit, elle se resserre.
class _IntroAnchor extends StatefulWidget {
  const _IntroAnchor({
    required this.show,
    required this.onDismiss,
    required this.child,
  });

  final bool show;
  final VoidCallback? onDismiss;
  final Widget child;

  @override
  State<_IntroAnchor> createState() => _IntroAnchorState();
}

class _IntroAnchorState extends State<_IntroAnchor> {
  final _link = LayerLink();
  final _portal = OverlayPortalController();

  bool get _visible => widget.show && widget.onDismiss != null;

  /// Le portail reste ouvert ; c'est son contenu qui disparaît (le
  /// contrôleur ne se pilote pas pendant un build).
  @override
  void initState() {
    super.initState();
    _portal.show();
  }

  @override
  Widget build(BuildContext context) => OverlayPortal(
    controller: _portal,
    overlayChildBuilder: (context) {
      if (!_visible) return const SizedBox.shrink();
      final screen = MediaQuery.sizeOf(context).width;
      return CompositedTransformFollower(
        link: _link,
        targetAnchor: Alignment.bottomLeft,
        offset: const Offset(0, 14),
        showWhenUnlinked: false,
        child: Align(
          alignment: Alignment.topLeft,
          child: _IntroBubble(
            maxWidth: screen - 32,
            onDismiss: widget.onDismiss!,
          ),
        ),
      );
    },
    child: CompositedTransformTarget(link: _link, child: widget.child),
  );
}

class _IntroBubble extends StatelessWidget {
  const _IntroBubble({required this.maxWidth, required this.onDismiss});

  final double maxWidth;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final width = maxWidth < 300 ? maxWidth : 300.0;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 22,
            top: -6,
            child: Transform.rotate(
              angle: 0.785398,
              child: SizedBox.square(
                dimension: 12,
                child: ColoredBox(color: c.fg1),
              ),
            ),
          ),
          Container(
            key: GameTitle.introKey,
            width: width,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: c.fg1,
              boxShadow: ForgeShadow.ofColors(ForgeColors.of(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Text(
                  AppStrings.of(context).gameIntroTitle,
                  style: ForgeText.ui(
                    ForgeSize.body,
                    color: c.bg,
                    weight: FontWeight.w700,
                  ),
                ),
                Text(
                  AppStrings.of(context).gameIntroBody,
                  style: ForgeText.ui(ForgeSize.body, color: c.bg),
                ),
                InkWell(
                  onTap: onDismiss,
                  child: SizedBox(
                    height: 28,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      widthFactor: 1,
                      child: Text(
                        AppStrings.of(context).gameIntroDismiss,
                        style:
                            ForgeText.ui(
                              ForgeSize.body,
                              color: c.bg,
                              weight: FontWeight.w700,
                            ).copyWith(
                              decoration: TextDecoration.underline,
                              decorationColor: c.bg,
                            ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
