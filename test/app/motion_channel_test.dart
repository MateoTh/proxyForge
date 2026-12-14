import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/app/app.dart';
import 'package:proxyforge/app/motion_channel.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_motion.dart';

import '../support/forge_fakes.dart';
import '../support/motion.dart';

/// FT-128 L0, AC-2 et AC-3 : « moins de mouvement » lu du système sur macOS
/// et Windows, par le canal `proxyforge/motion` des runners.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(SystemMotion.channelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void answer(Object? Function(MethodCall call) handler) {
    messenger.setMockMethodCallHandler(channel, (call) async => handler(call));
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  }

  /// Le runner pousse `changed` comme le ferait macOS ou Windows.
  Future<void> push(bool reduced) => messenger.handlePlatformMessage(
    SystemMotion.channelName,
    const StandardMethodCodec().encodeMethodCall(
      MethodCall('changed', reduced),
    ),
    (_) {},
  );

  test('the channel is proxyforge/motion', () {
    expect(SystemMotion.channelName, 'proxyforge/motion');
  });

  test('reads the system setting at start', () async {
    answer((call) => call.method == 'reduced' ? true : null);
    final motion = SystemMotion(enabled: true);
    addTearDown(motion.dispose);
    expect(motion.reduced.value, isFalse);
    await motion.start();
    expect(motion.reduced.value, isTrue);
  });

  test('follows the changes pushed by the runner', () async {
    answer((call) => false);
    final motion = SystemMotion(enabled: true);
    addTearDown(motion.dispose);
    await motion.start();
    expect(motion.reduced.value, isFalse);
    await push(true);
    expect(motion.reduced.value, isTrue);
    await push(false);
    expect(motion.reduced.value, isFalse);
  });

  test(
    'no runner (iOS, Android, web, tests): normal motion, no error',
    () async {
      // Aucun gestionnaire : MissingPluginException.
      final motion = SystemMotion(enabled: true);
      addTearDown(motion.dispose);
      await motion.start();
      expect(motion.reduced.value, isFalse);
    },
  );

  test('a runner error gives normal motion, no error', () async {
    answer((call) => throw PlatformException(code: 'boom'));
    final motion = SystemMotion(enabled: true);
    addTearDown(motion.dispose);
    await motion.start();
    expect(motion.reduced.value, isFalse);
  });

  test('an odd answer (not a bool) gives normal motion', () async {
    answer((call) => 'yes');
    final motion = SystemMotion(enabled: true);
    addTearDown(motion.dispose);
    await motion.start();
    expect(motion.reduced.value, isFalse);
  });

  test(
    'disabled (platforms without a runner): the channel is not called',
    () async {
      var calls = 0;
      answer((call) {
        calls++;
        return true;
      });
      final motion = SystemMotion(enabled: false);
      addTearDown(motion.dispose);
      await motion.start();
      expect(calls, 0);
      expect(motion.reduced.value, isFalse);
    },
  );

  test('only macOS and Windows desktop read the runner', () {
    expect(
      SystemMotion.readsRunner(isWeb: false, platform: TargetPlatform.macOS),
      isTrue,
    );
    expect(
      SystemMotion.readsRunner(isWeb: false, platform: TargetPlatform.windows),
      isTrue,
    );
    for (final p in [
      TargetPlatform.iOS,
      TargetPlatform.android,
      TargetPlatform.linux,
    ]) {
      expect(SystemMotion.readsRunner(isWeb: false, platform: p), isFalse);
    }
    expect(
      SystemMotion.readsRunner(isWeb: true, platform: TargetPlatform.macOS),
      isFalse,
    );
  });

  group('ProxyforgeApp — MotionScope (R2)', () {
    Future<BuildContext> pumpApp(
      WidgetTester tester, {
      ValueNotifier<bool>? system,
    }) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProxyforgeApp(
          cubit: ForgeHarness().build(),
          systemReducedMotion: system,
        ),
      );
      return tester.element(find.byType(ForgePage));
    }

    testWidgets('normal motion by default', (tester) async {
      final context = await pumpApp(tester);
      expect(ForgeMotion.reducedOf(context), isFalse);
      expect(find.byType(MotionScope), findsOneWidget);
    });

    testWidgets('the system flag of the runner reaches the pages, live', (
      tester,
    ) async {
      final system = ValueNotifier(false);
      addTearDown(system.dispose);
      final context = await pumpApp(tester, system: system);
      expect(ForgeMotion.reducedOf(context), isFalse);
      system.value = true;
      await tester.pump();
      expect(
        ForgeMotion.reducedOf(tester.element(find.byType(ForgePage))),
        isTrue,
      );
    });

    for (final MapEntry(key: name, value: v) in reducedMotionVariants.entries) {
      testWidgets('the Flutter flag reaches the pages ($name)', (tester) async {
        setReducedMotion(
          tester,
          reduceMotion: v.reduce,
          disableAnimations: v.disable,
        );
        final context = await pumpApp(tester);
        expect(ForgeMotion.reducedOf(context), isTrue);
      });
    }

    testWidgets('dialogs see the scope too (builder:)', (tester) async {
      final system = ValueNotifier(true);
      addTearDown(system.dispose);
      final context = await pumpApp(tester, system: system);
      late BuildContext inDialog;
      showDialog<void>(
        context: context,
        builder: (c) {
          inDialog = c;
          return const SizedBox();
        },
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(ForgeMotion.reducedOf(inDialog), isTrue);
    });
  });
}
