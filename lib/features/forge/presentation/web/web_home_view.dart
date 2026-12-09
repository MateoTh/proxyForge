import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';

import '../../domain/decklist_parser.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import '../widgets/card_tile.dart';
import '../widgets/forge_buttons.dart';
import 'web_app_bar.dart';
import 'web_decklist_field.dart';
import 'web_formats.dart';
import 'web_mention.dart';
import 'web_showcase.dart';
import 'web_steps.dart';
import 'web_your_cards.dart';

/// FT-089 : accueil ordinateur du web (phase idle, ≥ 720 px) — A1 sans
/// decklist, A3 avec, A4 avec l'exemple. Monté directement sous la barre,
/// sans l'enveloppe à marges de `ForgePage`.
///
/// Un `LayoutBuilder` au-dessus du défilement calcule les marges, le titre,
/// les colonnes et la largeur des étapes ; rien sous le `SliverFillRemaining`
/// ne mesure sa propre largeur. La carte decklist et son champ gardent leur
/// place dans l'arbre d'un état à l'autre (focus et curseur conservés).
class WebHomeView extends StatelessWidget {
  const WebHomeView({
    super.key,
    required this.state,
    required this.thumbnailImage,
    required this.onText,
    required this.onFile,
    required this.onPickFile,
    required this.onPreview,
    required this.onForge,
    required this.stepsKey,
    this.focusNode,
  });

  final ForgeState state;
  final ThumbnailImage thumbnailImage;
  final ValueChanged<String> onText;
  final void Function(String name, String text) onFile;
  final VoidCallback onPickFile;
  final VoidCallback onPreview;
  final VoidCallback onForge;

  /// Bloc des étapes, cible du lien « Comment ça marche » de la barre.
  final GlobalKey stepsKey;
  final FocusNode? focusNode;

  static const _parser = DecklistParser();

  /// Largeur utile à partir de laquelle on passe à deux colonnes.
  static const double twoColumns = 1000;

  @override
  Widget build(BuildContext context) {
    final text = state.input.text ?? '';
    final filled = state.hasDecklist;
    final parsed = _parser.parse(text);
    final recognized = parsed.entries.isNotEmpty;
    final example = text == webExampleDecklist;
    final canGo = state.canForge && recognized;
    final animate = !MediaQuery.disableAnimationsOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final padX = WebAppBar.padFor(width);
        final content = width - 2 * padX;
        final h1 = width > 900 ? 38.0 : 32.0;

        final left = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Hero(
              open: !filled,
              size: h1,
              readyLine: !recognized
                  ? null
                  : (example ? webExampleReadyLine : webReadyLine),
            ),
            SizedBox(height: filled ? 14 : 22),
            _DecklistCard(
              text: text,
              filled: filled,
              example: example,
              countLine: webCountLine(parsed),
              recognized: recognized,
              focusNode: focusNode,
              onText: onText,
              onFile: onFile,
              onPickFile: onPickFile,
              onPreview: canGo ? onPreview : null,
              onForge: canGo ? onForge : null,
            ),
            if (!filled) ...[const SizedBox(height: 14), const _Guarantees()],
          ],
        );
        final right = filled
            ? ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: WebYourCards(
                  key: ForgeKeys.webYourCards,
                  text: text,
                  print: state.settings.print,
                  thumbnailImage: thumbnailImage,
                  onSeeAll: canGo ? onPreview : null,
                ),
              )
            : WebShowcase(thumbnailImage: thumbnailImage, animate: animate);

        final Widget top;
        if (content >= twoColumns) {
          final free = content - 40 - 520 - 440;
          final leftW = (520 + free / 2).clamp(520.0, 620.0);
          final rightW = content - 40 - leftW;
          top = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: leftW, child: left),
              const SizedBox(width: 40),
              SizedBox(
                width: rightW,
                child: Center(child: right),
              ),
            ],
          );
        } else {
          top = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: left,
                ),
              ),
              const SizedBox(height: 40),
              Center(child: right),
            ],
          );
        }

        return CustomScrollView(
          // La page est courte : tout est construit, même sous le pli, pour
          // que « Comment ça marche » trouve les étapes.
          cacheExtent: 4000,
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(padX, 16, padX, 0),
              sliver: SliverToBoxAdapter(child: top),
            ),
            SliverFillRemaining(
              hasScrollBody: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 18),
                  const Spacer(),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      padX,
                      0,
                      padX,
                      filled ? 18 : 20,
                    ),
                    child: filled
                        ? const WebStepTrail(key: ForgeKeys.webStepTrail)
                        : KeyedSubtree(
                            key: ForgeKeys.webSteps,
                            child: WebSteps(key: stepsKey, width: content),
                          ),
                  ),
                  WebMention.long(key: ForgeKeys.webMention, padX: padX),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.open, required this.size, this.readyLine});

  final bool open;
  final double size;
  final String? readyLine;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    if (open) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              webHeroTitle,
              style: ForgeText.ui(
                size,
                color: c.fg1,
                weight: FontWeight.w700,
                height: 1.1,
              ).copyWith(letterSpacing: -0.03 * size),
            ),
          ),
          const SizedBox(height: 12),
          Text(webHeroLine, style: ForgeText.ui(16, color: c.fg3, height: 1.5)),
        ],
      );
    }
    final line = readyLine;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      spacing: 10,
      children: [
        Semantics(
          header: true,
          child: Text(
            webReadyTitle,
            style: ForgeText.ui(
              22,
              color: c.fg1,
              weight: FontWeight.w700,
            ).copyWith(letterSpacing: -0.02 * 22),
          ),
        ),
        if (line != null)
          Flexible(
            child: Text(
              line,
              overflow: TextOverflow.ellipsis,
              style: ForgeText.ui(13, color: c.fg3),
            ),
          ),
      ],
    );
  }
}

class _Guarantees extends StatelessWidget {
  const _Guarantees();

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Wrap(
      spacing: 18,
      runSpacing: 6,
      children: [
        for (final g in webGuarantees)
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Icon(ForgeIcons.check, size: 14, color: c.ok),
              Flexible(
                child: Text(g, style: ForgeText.ui(13, color: c.fg3)),
              ),
            ],
          ),
      ],
    );
  }
}

class _DecklistCard extends StatelessWidget {
  const _DecklistCard({
    required this.text,
    required this.filled,
    required this.example,
    required this.countLine,
    required this.recognized,
    required this.onText,
    required this.onFile,
    required this.onPickFile,
    required this.onPreview,
    required this.onForge,
    this.focusNode,
  });

  final String text;
  final bool filled;
  final bool example;
  final String countLine;
  final bool recognized;
  final FocusNode? focusNode;
  final ValueChanged<String> onText;
  final void Function(String name, String text) onFile;
  final VoidCallback onPickFile;
  final VoidCallback? onPreview;
  final VoidCallback? onForge;

  Future<void> _onDragDone(DropDoneDetails details) async {
    final file = details.files.firstOrNull;
    if (file == null) return;
    onFile(file.name, await file.readAsString());
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final header = Container(
      height: 44,
      padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.bd)),
      ),
      child: Row(
        children: [
          Text(
            'DECKLIST',
            style: ForgeText.ui(
              11,
              color: c.fg3,
              weight: FontWeight.w700,
            ).copyWith(letterSpacing: 0.06 * 11),
          ),
          const SizedBox(width: 10),
          if (!filled) ...[
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: Text.rich(
                  TextSpan(
                    text: webDropLead,
                    children: [
                      TextSpan(
                        text: webDropExt,
                        style: ForgeText.mono(12, color: c.fg3),
                      ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(12.5, color: c.fg3),
                ),
              ),
            ),
            const SizedBox(width: 4),
            ForgeGhostButton(
              key: ForgeKeys.webChooseFile,
              label: webChooseFileLabel,
              icon: ForgeIcons.fileUp,
              onPressed: onPickFile,
            ),
          ] else
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Row(
                    key: ForgeKeys.webCountLine,
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      Icon(
                        recognized ? ForgeIcons.checkCircle : ForgeIcons.alert,
                        size: 16,
                        color: recognized ? c.ok : c.wa,
                      ),
                      Flexible(
                        child: Text(
                          countLine,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ForgeText.ui(13, color: c.fg2),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    final footer = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.bd)),
      ),
      child: Wrap(
        alignment: filled ? WrapAlignment.end : WrapAlignment.spaceBetween,
        spacing: 10,
        runSpacing: 10,
        children: [
          if (!filled)
            ForgeTonalButton(
              key: ForgeKeys.webTryExample,
              label: webTryExampleLabel,
              icon: ForgeIcons.sparkles,
              onPressed: () => onText(webExampleDecklist),
            ),
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 10,
            children: [
              ForgeSecondaryButton(
                key: ForgeKeys.previewButton,
                label: webPreviewCardsLabel,
                icon: ForgeIcons.grid,
                height: 36,
                horizontalPadding: 16,
                onPressed: onPreview,
              ),
              ForgePrimaryButton(
                key: ForgeKeys.forgeButton,
                label: 'Forger',
                icon: ForgeIcons.hammer,
                onPressed: onForge,
              ),
            ],
          ),
        ],
      ),
    );

    return KeyedSubtree(
      key: ForgeKeys.webDropTarget,
      child: DropTarget(
        onDragDone: _onDragDone,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: c.sf,
            border: Border.all(color: c.bd),
          ),
          // FT-091 : remplie, la carte est cadrée à l'encre (filet `fg1` de
          // 2 px, sans anneau), posé par-dessus pour garder la mise en page.
          // Toujours présent (vide sinon) : l'arbre ne change pas de forme et
          // le champ garde le focus à la première frappe.
          foregroundDecoration: filled
              ? BoxDecoration(border: Border.all(color: c.fg1, width: 2))
              : const BoxDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              header,
              if (example)
                Container(
                  key: ForgeKeys.webExampleStrip,
                  padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                  decoration: BoxDecoration(
                    color: c.sf2,
                    border: Border(bottom: BorderSide(color: c.bd)),
                  ),
                  child: Row(
                    spacing: 10,
                    children: [
                      Icon(ForgeIcons.sparkles, size: 16, color: c.fg1),
                      Expanded(
                        child: Text(
                          webExampleLoaded,
                          style: ForgeText.ui(13, color: c.fg1),
                        ),
                      ),
                      ForgeGhostButton(
                        key: ForgeKeys.webClearExample,
                        label: webClearLabel,
                        color: c.fg1,
                        onPressed: () => onText(''),
                      ),
                    ],
                  ),
                ),
              WebDecklistField(
                key: ForgeKeys.decklistField,
                text: text,
                height: filled ? 230 : 196,
                focusNode: focusNode,
                onChanged: onText,
              ),
              footer,
            ],
          ),
        ),
      ),
    );
  }
}
