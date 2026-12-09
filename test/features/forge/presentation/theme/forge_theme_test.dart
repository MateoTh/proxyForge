import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/app/licenses.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_radius.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_shadow.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_text.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';

/// FT-091 AC-2 (polices) et AC-3 (thème Material explicite).
void main() {
  const ink = Color(0xFF123456);

  group('AC-2 — polices', () {
    test('AC-2 - Archivo et Martian Mono partout, web compris', () {
      expect(forgeFontFamily, 'Archivo');
      expect(forgeMonoFamily, 'Martian Mono');
    });

    test('AC-2 - ForgeText.ui pose wght', () {
      for (final w in [FontWeight.w400, FontWeight.w700]) {
        final s = ForgeText.ui(14, color: ink, weight: w);
        expect(s.fontFamily, 'Archivo');
        expect(s.fontWeight, w);
        expect(s.fontVariations, [FontVariation('wght', w.value.toDouble())]);
      }
    });

    test('AC-2 - ForgeText.ui refuse 500 et 600 (invariant 4)', () {
      for (final w in [FontWeight.w500, FontWeight.w600]) {
        expect(
          () => ForgeText.ui(14, color: ink, weight: w),
          throwsAssertionError,
        );
      }
    });

    test('AC-2 - ForgeText.mono est condensée : wdth 75 et wght', () {
      for (final w in [FontWeight.w400, FontWeight.w500]) {
        final s = ForgeText.mono(12, color: ink, weight: w);
        expect(s.fontFamily, 'Martian Mono');
        expect(s.fontFamilyFallback, isNull);
        expect(
          s.fontVariations,
          unorderedEquals([
            FontVariation('wght', w.value.toDouble()),
            const FontVariation('wdth', 75),
          ]),
        );
      }
    });

    test('AC-2 - ForgeText.display : Big Shoulders 800, 0,92, sans '
        'interlettrage', () {
      final s = ForgeText.display(44, color: ink);
      expect(s.fontFamily, 'Big Shoulders Display');
      expect(s.fontSize, 44);
      expect(s.fontWeight, FontWeight.w800);
      expect(s.fontVariations, [const FontVariation('wght', 800)]);
      expect(s.height, 0.92);
      expect(s.letterSpacing, 0);
      expect(s.color, ink);
    });

    test('AC-2 - les trois TTF et leurs OFL sont embarqués', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      for (final (family, file, ofl) in [
        ('Archivo', 'Archivo-Variable.ttf', 'OFL-Archivo.txt'),
        ('Martian Mono', 'MartianMono-Variable.ttf', 'OFL-MartianMono.txt'),
        (
          'Big Shoulders Display',
          'BigShouldersDisplay-Variable.ttf',
          'OFL-BigShoulders.txt',
        ),
      ]) {
        expect(File('assets/fonts/$file').existsSync(), isTrue, reason: file);
        expect(File('assets/fonts/$ofl').existsSync(), isTrue, reason: ofl);
        expect(
          pubspec,
          contains(
            '- family: $family\n      fonts:\n'
            '        - asset: assets/fonts/$file',
          ),
        );
        expect(pubspec, contains('- assets/fonts/$ofl'));
      }
    });

    test('AC-2 - Inter et JetBrains Mono ont disparu', () {
      for (final f in [
        'Inter-Variable.ttf',
        'OFL-Inter.txt',
        'JetBrainsMono-Variable.ttf',
        'OFL-JetBrainsMono.txt',
      ]) {
        expect(File('assets/fonts/$f').existsSync(), isFalse, reason: f);
      }
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, isNot(contains('Inter')));
      expect(pubspec, isNot(contains('JetBrains')));
    });

    test('AC-2 - les OFL sont dans proxyforgeLicenses', () async {
      final loaded = <String>[];
      final entries = await proxyforgeLicenses((path) async {
        loaded.add(path);
        return 'texte de $path';
      }).toList();
      expect(
        loaded,
        containsAll([
          'assets/fonts/OFL-Archivo.txt',
          'assets/fonts/OFL-MartianMono.txt',
          'assets/fonts/OFL-BigShoulders.txt',
        ]),
      );
      final packages = entries.expand((e) => e.packages).join(' | ');
      expect(packages, contains('Archivo'));
      expect(packages, contains('Martian Mono'));
      expect(packages, contains('Big Shoulders Display'));
      // Les licences FT-036 restent.
      expect(loaded, contains('assets/licenses/NOTICE.txt'));
    });
  });

  group('AC-3 — ThemeData explicite', () {
    for (final b in Brightness.values) {
      final t = forgeTheme(b);
      final c = b == Brightness.dark ? ForgeColors.dark : ForgeColors.light;
      final name = b.name;

      test('AC-3 - $name : ColorScheme sans graine', () {
        final s = t.colorScheme;
        expect(s.brightness, b);
        expect(s.primary, const Color(0xFFFF8C1A));
        expect(s.primary, c.pr);
        expect(s.onPrimary, c.onAccent);
        expect(s.secondary, c.fg1);
        expect(s.onSecondary, c.bg);
        expect(s.error, c.er);
        expect(s.onError, c.onError);
        expect(s.surface, c.sf);
        expect(s.onSurface, c.fg1);
        expect(s.onSurfaceVariant, c.fg3);
        expect(s.outline, c.bd);
        expect(s.outlineVariant, c.bd);
        expect(s.surfaceTint, Colors.transparent);
        expect(s.scrim, c.scrim);
        expect(s.inverseSurface, c.tip);
        expect(s.onInverseSurface, c.tipFg);
      });

      test('AC-3 - $name : fond, police, pas d\'éclaboussure', () {
        expect(t.scaffoldBackgroundColor, c.bg);
        expect(t.textTheme.bodyMedium?.fontFamily, 'Archivo');
        expect(t.splashFactory, NoSplash.splashFactory);
        expect(t.extension<ForgeColors>(), c);
      });

      test('AC-3 - $name : sélection de texte et curseur à l\'encre', () {
        final s = t.textSelectionTheme;
        expect(s.cursorColor, c.fg1);
        expect(s.selectionHandleColor, c.fg1);
        expect(s.selectionColor, c.fg1.withValues(alpha: .25));
      });

      test('AC-3 - $name : champs, bordure bd, focus fg1 2 px, rayon 0', () {
        final d = t.inputDecorationTheme;
        // Une bordure selon l'état : un champ `InputBorder.none` n'hérite
        // d'aucune bordure de thème.
        expect(d.enabledBorder, isNull);
        expect(d.focusedBorder, isNull);
        expect(d.border, isA<WidgetStateInputBorder>());
        OutlineInputBorder at(Set<WidgetState> states) {
          final b = WidgetStateProperty.resolveAs<InputBorder>(
            d.border!,
            states,
          );
          expect(b, isA<OutlineInputBorder>());
          return b as OutlineInputBorder;
        }

        final rest = at({});
        expect(rest.borderSide.color, c.bd);
        expect(rest.borderRadius, BorderRadius.zero);
        final f = at({WidgetState.focused});
        expect(f.borderSide.color, c.fg1);
        expect(f.borderSide.width, 2);
        expect(f.borderRadius, BorderRadius.zero);
      });

      test('AC-3 - $name : boutons à rayon 0, texte fg1, rempli orange', () {
        for (final style in [
          t.textButtonTheme.style,
          t.filledButtonTheme.style,
          t.outlinedButtonTheme.style,
          t.elevatedButtonTheme.style,
        ]) {
          final shape = style?.shape?.resolve({});
          expect(shape, isA<RoundedRectangleBorder>());
          expect(
            (shape! as RoundedRectangleBorder).borderRadius,
            BorderRadius.zero,
          );
        }
        expect(t.textButtonTheme.style?.foregroundColor?.resolve({}), c.fg1);
        expect(t.filledButtonTheme.style?.backgroundColor?.resolve({}), c.pr);
        expect(
          t.filledButtonTheme.style?.foregroundColor?.resolve({}),
          c.onAccent,
        );
      });

      test('AC-3 - $name : surfaces flottantes à rayon 0', () {
        RoundedRectangleBorder rr(ShapeBorder? s) {
          expect(s, isA<RoundedRectangleBorder>());
          return s! as RoundedRectangleBorder;
        }

        expect(rr(t.dialogTheme.shape).borderRadius, BorderRadius.zero);
        expect(t.dialogTheme.backgroundColor, c.sf);
        expect(rr(t.popupMenuTheme.shape).borderRadius, BorderRadius.zero);
        expect(t.popupMenuTheme.color, c.sf);
        expect(rr(t.bottomSheetTheme.shape).borderRadius, BorderRadius.zero);
        expect(t.bottomSheetTheme.backgroundColor, c.sf);
        expect(rr(t.snackBarTheme.shape).borderRadius, BorderRadius.zero);
        expect(t.snackBarTheme.backgroundColor, c.tip);
        final tip = t.tooltipTheme.decoration! as BoxDecoration;
        expect(tip.color, c.tip);
        expect(tip.borderRadius ?? BorderRadius.zero, BorderRadius.zero);
        expect(tip.boxShadow, ForgeShadow.of(b));
      });

      test('AC-3 - $name : progression orange, défilement fg3', () {
        expect(t.progressIndicatorTheme.color, c.pr);
        expect(t.progressIndicatorTheme.linearTrackColor, c.sf2);
        expect(t.scrollbarTheme.thumbColor?.resolve({}), c.fg3);
        expect(t.scrollbarTheme.radius, Radius.zero);
      });
    }

    Widget app(Brightness b, Widget child) => MaterialApp(
      theme: forgeTheme(b),
      home: Scaffold(body: Center(child: child)),
    );

    testWidgets('AC-3 - un TextButton par défaut a un texte fg1', (
      tester,
    ) async {
      for (final b in Brightness.values) {
        final c = b == Brightness.dark ? ForgeColors.dark : ForgeColors.light;
        await tester.pumpWidget(
          app(b, TextButton(onPressed: () {}, child: const Text('Lien'))),
        );
        // MaterialApp anime le changement de thème entre deux pompes.
        await tester.pumpAndSettle();
        final text = tester.widget<RichText>(
          find.descendant(
            of: find.text('Lien'),
            matching: find.byType(RichText),
          ),
        );
        expect(text.text.style?.color, c.fg1, reason: b.name);
      }
    });

    testWidgets('AC-3 - AlertDialog, Tooltip, PopupMenu et feuille : rayon 0', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          Brightness.light,
          Builder(
            builder: (context) => Column(
              children: [
                TextButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) =>
                        const AlertDialog(content: Text('Dialogue')),
                  ),
                  child: const Text('dialogue'),
                ),
                TextButton(
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    builder: (_) => const Text('Feuille'),
                  ),
                  child: const Text('feuille'),
                ),
                PopupMenuButton<int>(
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 1, child: Text('Option')),
                  ],
                  child: const Text('menu'),
                ),
                const Tooltip(message: 'Bulle', child: Text('bulle')),
              ],
            ),
          ),
        ),
      );

      ShapeBorder? materialShape(String text) => tester
          .widget<Material>(
            find
                .ancestor(of: find.text(text), matching: find.byType(Material))
                .first,
          )
          .shape;

      void square(ShapeBorder? s, String what) {
        expect(s, isA<RoundedRectangleBorder>(), reason: what);
        expect(
          (s! as RoundedRectangleBorder).borderRadius,
          BorderRadius.zero,
          reason: what,
        );
      }

      await tester.tap(find.text('dialogue'));
      await tester.pumpAndSettle();
      square(materialShape('Dialogue'), 'AlertDialog');
      Navigator.of(tester.element(find.text('Dialogue'))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text('feuille'));
      await tester.pumpAndSettle();
      square(materialShape('Feuille'), 'feuille modale');
      Navigator.of(tester.element(find.text('Feuille'))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text('menu'));
      await tester.pumpAndSettle();
      square(materialShape('Option'), 'PopupMenu');
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();

      final tip = tester.widget<Tooltip>(
        find.byWidgetPredicate((w) => w is Tooltip && w.message == 'Bulle'),
      );
      expect(tip.decoration, isNull, reason: 'le thème fixe la forme');
    });
  });

  group('AC-4 — rayons et ombre', () {
    test('AC-4 - ForgeRadius n\'expose que 0, 4 et 999', () {
      expect(ForgeRadius.none, 0);
      expect(ForgeRadius.card, 4);
      expect(ForgeRadius.pill, 999);
    });

    test('AC-4 - une seule ombre par thème', () {
      final dark = ForgeShadow.of(Brightness.dark);
      final light = ForgeShadow.of(Brightness.light);
      expect(dark, hasLength(1));
      expect(light, hasLength(1));
      for (final s in [dark.single, light.single]) {
        expect(s.offset, const Offset(0, 10));
        expect(s.blurRadius, 30);
        expect(s.spreadRadius, 0);
      }
      // rgba(0,0,0,.45) et rgba(20,17,13,.18).
      final d = dark.single.color, l = light.single.color;
      expect((d.r, d.g, d.b), (0.0, 0.0, 0.0));
      expect(d.a, closeTo(.45, .003));
      expect(
        ((l.r * 255).round(), (l.g * 255).round(), (l.b * 255).round()),
        (20, 17, 13),
      );
      expect(l.a, closeTo(.18, .003));
    });
  });

  test('AC-2 - aucune police n\'est choisie selon la plateforme', () {
    // forgeMonoFamilyFor et forgeMonoFallback sont supprimés.
    final src = File('lib/features/forge/presentation/theme/forge_theme.dart')
        .readAsStringSync();
    expect(src, isNot(contains('forgeMonoFamilyFor')));
    expect(src, isNot(contains('forgeMonoFallback')));
    expect(src, isNot(contains('kIsWeb')));
    expect(kIsWeb, isFalse);
  });
}
