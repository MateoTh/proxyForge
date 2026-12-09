import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_formats.dart';
import 'package:proxyforge/features/forge/presentation/mobile/widgets/mobile_buttons.dart';
import 'package:proxyforge/features/forge/presentation/mobile/widgets/mobile_card_tile.dart';
import 'package:proxyforge/features/forge/presentation/mobile/widgets/mobile_step_list.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_icons.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/card_tile.dart';
import 'package:proxyforge/features/forge/presentation/widgets/forge_buttons.dart';
import 'package:proxyforge/features/forge/presentation/widgets/forge_checkbox.dart';
import 'package:proxyforge/features/forge/presentation/widgets/forge_segmented.dart';
import 'package:proxyforge/features/forge/presentation/widgets/forge_slider.dart';
import 'package:proxyforge/features/forge/presentation/widgets/forge_switch.dart';
import 'package:proxyforge/features/forge/presentation/widgets/printing_tile.dart';
import 'package:proxyforge/features/forge/presentation/widgets/step_list.dart';

import '../../../../support/images.dart';

/// FT-091 AC-5 / AC-6 : règle de l'orange. L'accent ne sert qu'à l'action
/// principale, à ce qui est en cours et à la progression ; le reste passe à
/// l'encre (`fg1`, inverse `fg1` / `bg` pour l'option choisie).

ForgeColors _colors(Brightness b) =>
    b == Brightness.dark ? ForgeColors.dark : ForgeColors.light;

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  Brightness brightness = Brightness.dark,
  double width = 600,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(brightness),
      home: Scaffold(
        body: Center(
          child: SizedBox(width: width, child: child),
        ),
      ),
    ),
  );
  // Material anime couleurs et styles quand le même bouton change d'état
  // entre deux pompes (kThemeChangeDuration, 200 ms).
  // Un changement de thème (200 ms) puis l'animation du bouton (200 ms).
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

Iterable<Widget> _below(WidgetTester tester, Finder root) => find
    .descendant(of: root, matching: find.byWidgetPredicate((_) => true))
    .evaluate()
    .map((e) => e.widget);

Iterable<BoxDecoration> _boxes(WidgetTester tester, Finder root) => _below(
  tester,
  root,
).whereType<DecoratedBox>().map((d) => d.decoration).whereType<BoxDecoration>();

/// Toute couleur d'accent posée sous [root] : texte, icône, fond, bordure,
/// ombre, `Material`.
List<String> accentUses(WidgetTester tester, Finder root, ForgeColors c) {
  final accent = {c.pr, c.prt, c.prbg};
  final bad = <String>[];
  for (final w in _below(tester, root)) {
    if (w is RichText) {
      w.text.visitChildren((s) {
        if (s is TextSpan && accent.contains(s.style?.color)) {
          bad.add('texte « ${s.toPlainText()} »');
        }
        return true;
      });
    }
    if (w is DecoratedBox && w.decoration is BoxDecoration) {
      final d = w.decoration as BoxDecoration;
      if (accent.contains(d.color)) bad.add('fond');
      final b = d.border;
      if (b is Border) {
        for (final s in [b.top, b.right, b.bottom, b.left]) {
          if (s.style != BorderStyle.none && accent.contains(s.color)) {
            bad.add('bordure');
          }
        }
      }
      for (final s in d.boxShadow ?? const <BoxShadow>[]) {
        if (accent.contains(s.color)) bad.add('ombre');
      }
    }
    if (w is ColoredBox && accent.contains(w.color)) bad.add('fond');
    if (w is Material && accent.contains(w.color)) bad.add('Material');
    if (w is SpinningLoader && accent.contains(w.color)) bad.add('loader');
  }
  return bad;
}

/// Une bordure uniforme de [color] et de [width] px.
bool _hasFrame(BoxDecoration d, Color color, double width) {
  final b = d.border;
  return b is Border &&
      b.isUniform &&
      b.top.color == color &&
      b.top.width == width &&
      b.top.style == BorderStyle.solid;
}

bool _square(BoxDecoration d) =>
    d.shape == BoxShape.rectangle &&
    (d.borderRadius == null || d.borderRadius == BorderRadius.zero);

Color? _textColor(WidgetTester tester, String text) => tester
    .widget<RichText>(
      find.descendant(of: find.text(text), matching: find.byType(RichText)),
    )
    .text
    .style
    ?.color;

Printing _print(String set, String number) => Printing(
  set: set,
  setName: set.toUpperCase(),
  number: number,
  lang: 'en',
  name: "Nadier's Nightblade",
  printedName: null,
  artist: 'Artiste',
  frameEffects: const [],
  releasedAt: DateTime(2023),
  paper: true,
  digital: false,
  thumbnailUrl: Uri.parse('https://c/normal/$set-$number.jpg'),
  layout: 'normal',
);

PreviewCard _card() => PreviewCard(
  key: const CardKey('cmm-641'),
  originalKey: const CardKey('cmm-641'),
  name: "Nadier's Nightblade",
  set: 'cmm',
  number: '641',
  qty: 1,
  dfc: false,
  thumbnailUrl: Uri.parse('https://c/normal/cmm-641.jpg'),
  oracleId: 'O',
);

ImageProvider _image(Uri _) => MemoryImage(kTransparentImage);

void main() {
  group('AC-5 — sélections à l\'encre', () {
    for (final b in Brightness.values) {
      testWidgets('AC-5 - ${b.name} : l\'option choisie d\'un segmenté est en '
          'inverse fg1 / bg', (tester) async {
        final c = _colors(b);
        await _pump(
          tester,
          ForgeSegmented<int>(
            values: const [2, 3, 4],
            selected: 2,
            label: (v) => '×$v',
            marked: 3,
            onChanged: (_) {},
          ),
          brightness: b,
        );
        final chosen = _boxes(
          tester,
          find.byKey(ForgeKeys.segment(2)),
        ).where((d) => d.color != null);
        expect(chosen.map((d) => d.color), contains(c.fg1));
        expect(_textColor(tester, '×2'), c.bg);
        expect(_textColor(tester, '×3'), c.fg3);
        expect(_textColor(tester, '×4'), c.fg3);
        final seg = find.byType(ForgeSegmented<int>);
        for (final d in _boxes(tester, seg)) {
          // Le point « modifiée » (liste C) reste rond.
          if (d.shape == BoxShape.circle) continue;
          expect(_square(d), isTrue, reason: 'rayon 0');
        }
        expect(accentUses(tester, seg, c), isEmpty);
      });
    }

    testWidgets('AC-5 - interrupteur activé : piste fg1, pouce bg, carré', (
      tester,
    ) async {
      final c = _colors(Brightness.dark);
      await _pump(
        tester,
        ForgeSwitch(label: 'Upscale', value: true, onChanged: (_) {}),
      );
      final boxes = _boxes(tester, find.byType(ForgeSwitch)).toList();
      expect(boxes.map((d) => d.color), containsAll([c.fg1, c.bg]));
      for (final d in boxes) {
        expect(_square(d), isTrue, reason: 'piste et pouce carrés');
      }
      expect(accentUses(tester, find.byType(ForgeSwitch), c), isEmpty);
    });

    testWidgets('AC-5 - case cochée : fond fg1, coche bg, carrée', (
      tester,
    ) async {
      final c = _colors(Brightness.light);
      await _pump(
        tester,
        const ForgeCheckboxIndicator(checked: true),
        brightness: Brightness.light,
      );
      final root = find.byType(ForgeCheckboxIndicator);
      final boxes = _boxes(tester, root).toList();
      expect(boxes.map((d) => d.color), contains(c.fg1));
      for (final d in boxes) {
        expect(_square(d), isTrue);
      }
      final icon = tester.widget<Icon>(
        find.descendant(of: root, matching: find.byType(Icon)),
      );
      expect(icon.color, c.bg);
      expect(accentUses(tester, root, c), isEmpty);
    });

    testWidgets('AC-5 - curseur : piste active et pouce fg1, sans arrondi', (
      tester,
    ) async {
      final c = _colors(Brightness.dark);
      await _pump(
        tester,
        ForgeSlider(
          label: 'Marge',
          value: 5,
          max: 10,
          step: 1,
          display: '5 mm',
          onChanged: (_) {},
        ),
      );
      final data = tester
          .widget<SliderTheme>(
            find.descendant(
              of: find.byType(ForgeSlider),
              matching: find.byType(SliderTheme),
            ),
          )
          .data;
      expect(data.activeTrackColor, c.fg1);
      final slider = tester.allRenderObjects.firstWhere(
        (r) => r.runtimeType.toString() == '_RenderSlider',
      );
      bool accentPaint(Symbol _, List<dynamic> args) =>
          args.whereType<Paint>().any(
            (p) => {
              c.pr,
              c.prt,
              c.prbg,
            }.map((x) => x.toARGB32()).contains(p.color.toARGB32()),
          );
      expect(slider, isNot(paints..something(accentPaint)));
      expect(slider, isNot(paints..circle()));
      expect(slider, isNot(paints..rrect()));
      expect(
        slider,
        paints..something(
          (m, args) =>
              m == #drawRect &&
              args.whereType<Paint>().any(
                (p) => p.color.toARGB32() == c.fg1.toARGB32(),
              ),
        ),
      );
    });

    testWidgets('AC-5 - « Choisir un fichier… » (bouton fantôme) est en fg1', (
      tester,
    ) async {
      final c = _colors(Brightness.light);
      await _pump(
        tester,
        ForgeGhostButton(
          label: 'Choisir un fichier…',
          icon: ForgeIcons.fileUp,
          onPressed: () {},
        ),
        brightness: Brightness.light,
      );
      expect(_textColor(tester, 'Choisir un fichier…'), c.fg1);
      expect(accentUses(tester, find.byType(ForgeGhostButton), c), isEmpty);
    });

    testWidgets(
      'AC-5 - bouton tonal (« Essayer avec un exemple ») à l\'encre',
      (tester) async {
        final c = _colors(Brightness.dark);
        await _pump(
          tester,
          ForgeTonalButton(label: 'Essayer avec un exemple', onPressed: () {}),
        );
        expect(_textColor(tester, 'Essayer avec un exemple'), c.fg1);
        expect(accentUses(tester, find.byType(ForgeTonalButton), c), isEmpty);
      },
    );

    testWidgets('AC-5 - bouton secondaire, actif compris : sf, filet bd, '
        'texte fg1, rayon 0', (tester) async {
      final c = _colors(Brightness.dark);
      for (final active in [false, true]) {
        await _pump(
          tester,
          ForgeSecondaryButton(
            label: 'Réglages…',
            active: active,
            onPressed: () {},
          ),
        );
        final root = find.byType(ForgeSecondaryButton);
        final m = tester.widget<Material>(
          find.descendant(of: root, matching: find.byType(Material)).first,
        );
        final shape = m.shape! as RoundedRectangleBorder;
        expect(shape.borderRadius, BorderRadius.zero);
        expect(shape.side.color, active ? c.fg1 : c.bd);
        expect(_textColor(tester, 'Réglages…'), c.fg1);
        expect(accentUses(tester, root, c), isEmpty, reason: 'active=$active');
      }
    });

    testWidgets('AC-5 - impression sélectionnée : filet fg1 de 2 px, '
        'pas d\'orange', (tester) async {
      final c = _colors(Brightness.dark);
      await _pump(
        tester,
        PrintingTile(
          variant: ArtworkVariant(
            set: 'cmm',
            number: '641',
            languages: {'en': _print('cmm', '641')},
            isCurrent: true,
          ),
          thumbnailImage: _image,
          onTap: () {},
        ),
      );
      final root = find.byType(PrintingTile);
      expect(find.text('Sélectionnée'), findsOneWidget);
      expect(
        _boxes(tester, root).where((d) => _hasFrame(d, c.fg1, 2)),
        isNotEmpty,
      );
      expect(accentUses(tester, root, c), isEmpty);
    });
  });

  group('AC-6 — l\'orange pour l\'action principale', () {
    for (final b in Brightness.values) {
      testWidgets('AC-6 - ${b.name} : bouton principal pr / onAccent, rayon 0 ;'
          ' désactivé sf2 / fg3 à 0,6', (tester) async {
        final c = _colors(b);
        for (final (name, build) in <(String, Widget Function(VoidCallback?))>[
          ('desktop', (f) => ForgePrimaryButton(label: 'Forger', onPressed: f)),
          ('mobile', (f) => MobilePrimaryButton(label: 'Forger', onPressed: f)),
        ]) {
          for (final enabled in [true, false]) {
            await _pump(tester, build(enabled ? () {} : null), brightness: b);
            final button = find.text('Forger');
            final m = tester.widget<Material>(
              find.ancestor(of: button, matching: find.byType(Material)).first,
            );
            final shape = m.shape! as RoundedRectangleBorder;
            expect(shape.borderRadius, BorderRadius.zero, reason: name);
            final opacity = find.ancestor(
              of: button,
              matching: find.byType(Opacity),
            );
            if (enabled) {
              expect(m.color, c.pr, reason: name);
              expect(_textColor(tester, 'Forger'), c.onAccent, reason: name);
              for (final o in tester.widgetList<Opacity>(opacity)) {
                expect(o.opacity, 1, reason: name);
              }
            } else {
              expect(m.color, c.sf2, reason: name);
              expect(_textColor(tester, 'Forger'), c.fg3, reason: name);
              expect(
                tester.widgetList<Opacity>(opacity).map((o) => o.opacity),
                contains(0.6),
                reason: name,
              );
            }
          }
        }
      });
    }

    testWidgets('AC-6 - bouton destructif : er / onError, rayon 0', (
      tester,
    ) async {
      for (final b in Brightness.values) {
        final c = _colors(b);
        await _pump(
          tester,
          ForgeDestructiveButton(label: 'Supprimer', onPressed: () {}),
          brightness: b,
        );
        final m = tester.widget<Material>(
          find
              .ancestor(
                of: find.text('Supprimer'),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(m.color, c.er);
        expect(
          (m.shape! as RoundedRectangleBorder).borderRadius,
          BorderRadius.zero,
        );
        expect(_textColor(tester, 'Supprimer'), c.onError);
      }
    });

    // Le mobile n'affiche pas l'étape upscale : l'étape à venir est le PDF.
    const steps = [
      StepProgress(step: ForgeStep.parse, status: StepStatus.done),
      StepProgress(step: ForgeStep.resolve, status: StepStatus.skipped),
      StepProgress(step: ForgeStep.download, status: StepStatus.active),
      StepProgress(step: ForgeStep.pdf, status: StepStatus.todo),
    ];

    for (final (name, list, title)
        in <(String, Widget, String Function(ForgeStep))>[
          ('desktop', const StepList(steps: steps), stepTitle),
          ('mobile', const MobileStepList(steps: steps), mobileStepTitle),
        ]) {
      testWidgets('AC-6 - $name : les quatre états des étapes', (tester) async {
        final c = _colors(Brightness.light);
        await _pump(tester, list, brightness: Brightness.light);
        await tester.pump(const Duration(milliseconds: 100));

        expect(_textColor(tester, title(ForgeStep.download)), c.prt);
        expect(_textColor(tester, title(ForgeStep.parse)), c.fg1);
        expect(_textColor(tester, title(ForgeStep.pdf)), c.fg4);
        expect(_textColor(tester, title(ForgeStep.resolve)), c.fg3);

        final loader = tester.widget<SpinningLoader>(
          find.byType(SpinningLoader),
        );
        expect(loader.color, c.pr, reason: 'icône de l\'étape active');
        final icons = tester.widgetList<Icon>(find.byType(Icon)).toList();
        expect(
          icons.where((i) => i.icon == ForgeIcons.checkCircle).single.color,
          c.ok,
          reason: 'done : icône ok',
        );
        final dash = icons.where((i) => i.icon == ForgeIcons.minus).single;
        expect(dash.color, c.fg3, reason: 'skipped : tiret fg3');
        expect(
          icons.where((i) => i.icon == ForgeIcons.circle).single.color,
          c.fg4,
          reason: 'todo : fg4',
        );
      });
    }

    testWidgets('AC-6 - la carte ouverte dans le panneau porte un filet pr '
        'de 2 px', (tester) async {
      final c = _colors(Brightness.dark);
      for (final open in [true, false]) {
        await _pump(
          tester,
          CardTile(
            card: _card(),
            thumbnailImage: _image,
            open: open,
            onTap: () {},
          ),
          width: 180,
        );
        final boxes = _boxes(tester, find.byType(CardTile));
        expect(
          boxes.where((d) => _hasFrame(d, c.pr, 2)),
          open ? isNotEmpty : isEmpty,
          reason: 'open=$open',
        );
      }
    });

    testWidgets('AC-6 - mobile : la carte ouverte dans la feuille porte un '
        'filet pr de 2 px', (tester) async {
      final c = _colors(Brightness.light);
      for (final open in [true, false]) {
        await _pump(
          tester,
          MobileCardTile(
            card: _card(),
            thumbnailImage: _image,
            open: open,
            onTap: () {},
          ),
          brightness: Brightness.light,
          width: 120,
        );
        final boxes = _boxes(tester, find.byType(MobileCardTile));
        expect(
          boxes.where((d) => _hasFrame(d, c.pr, 2)),
          open ? isNotEmpty : isEmpty,
          reason: 'open=$open',
        );
      }
    });

    testWidgets('AC-4 - les images de cartes ont le rayon 4', (tester) async {
      await _pump(
        tester,
        CardTile(
          card: _card(),
          thumbnailImage: _image,
          open: false,
          onTap: () {},
        ),
        width: 180,
      );
      final clips = tester.widgetList<ClipRRect>(
        find.descendant(
          of: find.byType(CardTile),
          matching: find.byType(ClipRRect),
        ),
      );
      expect(clips, isNotEmpty);
      for (final clip in clips) {
        expect(clip.borderRadius, BorderRadius.circular(4));
      }
    });
  });
}
