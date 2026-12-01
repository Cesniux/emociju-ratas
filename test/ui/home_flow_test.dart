import 'package:emociju_ratas/copy/strings.dart';
import 'package:emociju_ratas/data/jausmu_ratas.dart';
import 'package:emociju_ratas/data/models.dart';
import 'package:emociju_ratas/data/wheels.dart';
import 'package:emociju_ratas/state/app_scope.dart';
import 'package:emociju_ratas/state/app_settings.dart';
import 'package:emociju_ratas/state/settings_store.dart';
import 'package:emociju_ratas/theme/colors.dart';
import 'package:emociju_ratas/ui/home_screen.dart';
import 'package:emociju_ratas/wheel/sunburst_layout.dart';
import 'package:emociju_ratas/wheel/wheel_targets.dart';
import 'package:emociju_ratas/wheel/wheel_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/pump_app.dart';

void main() {
  testWidgets('the saved wheel is on screen after the very first frame', (
    tester,
  ) async {
    await pumpApp(tester, store: MemorySettingsStore(wheelId: 'jausmu-ratas'));
    // One pump only: nothing loads after the first frame.
    expect(find.text('Kaip dabar jautiesi?'), findsWidgets);
    final view = tester.widget<WheelView>(find.byType(WheelView));
    expect(view.wheel.id, 'jausmu-ratas');
  });

  test('v1.0.0 picture choice migrates to a wheel id', () async {
    for (final (index, id) in [
      (0, 'jausmu-ratas'),
      (1, 'plutchik'),
      (2, 'jausmu-seimos'),
      (3, 'jausmu-ratas'),
    ]) {
      SharedPreferences.setMockInitialValues({'selectedImage': index});
      final store = await PrefsSettingsStore.load();
      expect(store.wheelId, id);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey(PrefsSettingsStore.legacyKey), isFalse);
    }
  });

  testWidgets('the wheel is for looking: words are read, not buttons', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester);
    await tester.pumpAndSettle();
    final node = tester.getSemantics(find.bySemanticsLabel('Nuobodus').first);
    expect(node.flagsCollection.isButton, isFalse);
    await tester.tap(find.byKey(HomeScreen.wheelKey));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    semantics.dispose();
  });

  testWidgets('the flower at the bottom right opens a drawer of wheels; '
      'help sits just left of it', (tester) async {
    final store = await pumpApp(tester);
    await tester.pumpAndSettle();
    final flower = find.byTooltip('Keisti ratą');
    expect(find.text('Keisti ratą'), findsNothing, reason: 'an icon, no text');
    expect(tester.getCenter(flower).dx, greaterThan(330));
    expect(tester.getCenter(flower).dy, greaterThan(780));
    final help = tester.getRect(find.byTooltip('Kaip naudotis'));
    final flowerRect = tester.getRect(flower);
    expect(help.right, lessThan(flowerRect.left), reason: '? on the left');
    expect(flowerRect.left - help.right, lessThan(20), reason: 'side by side');
    expect(help.center.dy, closeTo(flowerRect.center.dy, 1));
    await tester.tap(flower);
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('Pasirink emocijų ratą'), findsOneWidget);
    expect(find.text('Spalvos'), findsNothing, reason: 'lives in settings');

    await tester.tap(find.text('Plutchiko gėlė'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(store.wheelId, 'plutchik');
  });

  testWidgets('settings sit at the left, a little in from the corner, '
      'smaller than help and the flower and level with them', (tester) async {
    await pumpApp(tester);
    await tester.pumpAndSettle();
    final gear = tester.getRect(find.byTooltip('Nustatymai'));
    final help = tester.getRect(find.byTooltip('Kaip naudotis'));
    final flower = tester.getRect(find.byTooltip('Keisti ratą'));
    expect(gear.left, inInclusiveRange(20, 32), reason: 'in from the corner');
    expect(gear.center.dy, closeTo(help.center.dy, 1));
    expect(gear.center.dy, closeTo(flower.center.dy, 1));
    expect(gear.width, lessThan(help.width));
    expect(help.width, lessThan(flower.width));
    expect(gear.width, greaterThanOrEqualTo(48), reason: 'still easy to tap');
    expect(gear.center.dy, greaterThan(780), reason: 'at the bottom');
  });

  testWidgets('settings hold word form (with both forms) and colours; the '
      'colours follow the phone unless chosen', (tester) async {
    final store = await pumpApp(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Nustatymai'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);

    await tester.tap(find.text('pavargusi'));
    await tester.pumpAndSettle();
    expect(store.wordForm, WordForm.feminine);

    await tester.tap(find.text('pavargęs(-usi)'));
    await tester.pumpAndSettle();
    expect(store.wordForm, WordForm.both);
    expect(
      find.text('Abi formos kartu, jei netinka nė viena.'),
      findsOneWidget,
    );

    final colours = tester.widget<SegmentedButton<ThemeMode>>(
      find.byType(SegmentedButton<ThemeMode>),
    );
    expect(colours.selected, {ThemeMode.system}, reason: 'the default');
    expect(colours.segments.first.value, ThemeMode.system, reason: 'first');

    await tester.tap(find.text('Tamsios'));
    await tester.pumpAndSettle();
    expect(store.themeMode, ThemeMode.dark);
    expect(
      Theme.of(tester.element(find.text('Nustatymai').last)).brightness,
      Brightness.dark,
    );
  });

  test('a colour choice saved by an older test build is dropped once, so '
      'the colours follow the phone', () async {
    SharedPreferences.setMockInitialValues({
      PrefsSettingsStore.oldThemeKey: 'light',
    });
    final store = await PrefsSettingsStore.load();
    expect(store.themeMode, isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey(PrefsSettingsStore.oldThemeKey), isFalse);

    await store.setThemeMode(ThemeMode.dark);
    final again = await PrefsSettingsStore.load();
    expect(again.themeMode, ThemeMode.dark, reason: 'a new choice stays');
  });

  testWidgets('zoomed in: the question steps aside and no button appears; '
      'pinched whole again, it comes back', (tester) async {
    await pumpApp(tester);
    await tester.pumpAndSettle();
    final buttons = find.byType(IconButton).evaluate().length;
    final helpBefore = tester.getRect(find.byTooltip('Kaip naudotis'));

    final controller = tester
        .widget<InteractiveViewer>(find.byType(InteractiveViewer))
        .transformationController!;
    controller.value = Matrix4.diagonal3Values(2, 2, 1);
    await tester.pumpAndSettle();
    expect(find.byType(IconButton).evaluate(), hasLength(buttons));
    expect(find.byTooltip('Atstatyti'), findsNothing);
    expect(tester.getRect(find.byTooltip('Kaip naudotis')), helpBefore);
    // The question and hint fade away so the wheel can use the whole
    // screen; the buttons stay.
    expect(find.byTooltip('Nustatymai').hitTestable(), findsOneWidget);
    final fade = tester.widget<AnimatedOpacity>(
      find
          .ancestor(
            of: find.text('Kaip dabar jautiesi?').last,
            matching: find.byType(AnimatedOpacity),
          )
          .first,
    );
    expect(fade.opacity, 0);

    controller.value = Matrix4.identity();
    await tester.pumpAndSettle();
    expect(
      find.text('Kaip dabar jautiesi?').last.hitTestable(),
      findsOneWidget,
    );
  });

  testWidgets('first opening: a card shows how to zoom with two fingers, '
      'and lets every touch through', (tester) async {
    final store = await pumpApp(tester);
    await tester.pumpAndSettle();
    expect(find.text(S.pinchTitle), findsOneWidget);
    expect(find.text(S.pinchBody), findsOneWidget);
    expect(store.pinchHints, 1, reason: 'this opening counted');
    expect(find.text(S.pinchTitle).hitTestable(), findsNothing);
    // Clear of the buttons and above them.
    final card = tester.getRect(find.byType(PinchHint));
    final help = tester.getRect(find.byTooltip('Kaip naudotis'));
    expect(card.bottom, lessThan(help.top));

    // Zooming once is enough: it goes and does not come back.
    final controller = tester
        .widget<InteractiveViewer>(find.byType(InteractiveViewer))
        .transformationController!;
    controller.value = Matrix4.diagonal3Values(2, 2, 1);
    await tester.pumpAndSettle();
    expect(find.text(S.pinchTitle), findsNothing);
    expect(store.pinchHints, AppSettings.pinchHintOpenings);
  });

  testWidgets('the zoom card goes at the first touch, and stops after three '
      'openings', (tester) async {
    final store = await pumpApp(tester, store: MemorySettingsStore());
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(200, 120));
    await tester.pumpAndSettle();
    expect(find.text(S.pinchTitle), findsNothing);
    expect(store.pinchHints, 1, reason: 'not learned, only put away');

    for (final (before, shown) in [(1, true), (2, true), (3, false)]) {
      await tester.pumpWidget(const SizedBox.shrink());
      final s = await pumpApp(
        tester,
        store: MemorySettingsStore(pinchHints: before),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(S.pinchTitle),
        shown ? findsOneWidget : findsNothing,
        reason: 'after $before',
      );
      expect(s.pinchHints, shown ? before + 1 : before);
    }
  });

  testWidgets('holding a finger on a wheel word copies it', (tester) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pumpApp(tester, store: MemorySettingsStore(wordForm: WordForm.both));
    await tester.pumpAndSettle();
    final view = tester.state<WheelViewState>(find.byType(WheelView));
    final layout = view.layout! as SunburstLayout;
    final id = jausmuRatas.roots[2].children
        .firstWhere((m) => m.feeling.word.masculine == 'pavargęs')
        .feeling
        .id;
    final box = tester.getTopLeft(find.byType(WheelTargets));
    await tester.longPressAt(box + layout.centroidOf(id));
    await tester.pumpAndSettle();
    expect(copied, ['pavargęs(-usi)']);
    expect(find.text('Nukopijuota: pavargęs(-usi)'), findsOneWidget);
  });

  testWidgets('screen readers hear both forms and can copy a word', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, store: MemorySettingsStore(wordForm: WordForm.both));
    await tester.pumpAndSettle();
    final node = tester.getSemantics(
      find.bySemanticsLabel('Pavargęs arba pavargusi').first,
    );
    expect(
      node.getSemanticsData().customSemanticsActionIds,
      isNotEmpty,
      reason: '"Kopijuoti"',
    );
    semantics.dispose();
  });

  testWidgets('the hint shows on the first opening, then every third', (
    tester,
  ) async {
    final hint = wheelById(defaultWheelId).hint;
    for (final (before, shown) in [
      (0, true),
      (1, false),
      (2, false),
      (3, true),
      (4, false),
      (6, true),
    ]) {
      final store = await pumpApp(
        tester,
        store: MemorySettingsStore(launchCount: before),
      );
      await tester.pumpAndSettle();
      expect(store.launchCount, before + 1, reason: 'this opening counted');
      expect(
        find.text(hint).hitTestable(),
        shown ? findsOneWidget : findsNothing,
        reason: 'opening ${before + 1}',
      );
      expect(find.text('Kaip dabar jautiesi?').hitTestable(), findsOneWidget);
      // A fresh start for the next opening.
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('after switching light and dark the wheel words have the full '
      'ink colour, not the blend the theme passes through', (tester) async {
    await pumpApp(tester);
    await tester.pumpAndSettle();
    final settings = tester.widget<AppScope>(find.byType(AppScope)).settings;
    Color ink() =>
        tester.state<WheelViewState>(find.byType(WheelView)).layout!.colors.ink;
    expect(ink(), AppColors.light.ink);

    settings.setThemeMode(ThemeMode.dark);
    // Frame by frame through the theme's cross-fade.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pumpAndSettle();
    expect(ink(), AppColors.dark.ink);

    settings.setThemeMode(ThemeMode.light);
    await tester.pumpAndSettle();
    expect(ink(), AppColors.light.ink);
  });

  testWidgets('"Kaip naudotis" has no back arrow on top; "Grįžti" below', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kaip naudotis'));
    await tester.pumpAndSettle();
    expect(find.byType(BackButton), findsNothing);
    expect(find.byType(AppBar), findsNothing);
    final back = find.text('Grįžti');
    expect(tester.getCenter(back).dy, greaterThan(780));
    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(find.text('Kaip dabar jautiesi?').hitTestable(), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('home meets tap-target and contrast guidelines '
        '(${brightness.name})', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpApp(tester, brightness: brightness);
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });
  }

  testWidgets('large text (200%) on a small phone does not overflow', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(320, 568), textScale: 2);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
