import 'package:emociju_ratas/copy/strings.dart';
import 'package:emociju_ratas/data/jausmu_ratas.dart';
import 'package:emociju_ratas/data/models.dart';
import 'package:emociju_ratas/data/wheels.dart';
import 'package:emociju_ratas/state/app_scope.dart';
import 'package:emociju_ratas/state/app_settings.dart';
import 'package:emociju_ratas/state/settings_store.dart';
import 'package:emociju_ratas/theme/colors.dart';
import 'package:emociju_ratas/ui/guide_icon.dart';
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
  testWidgets('the one wheel is on screen after the very first frame, with '
      'two buttons and none to change it', (tester) async {
    await pumpApp(tester);
    // One pump only: nothing loads after the first frame.
    expect(find.text('Kaip dabar jautiesi?'), findsWidgets);
    final view = tester.widget<WheelView>(find.byType(WheelView));
    expect(view.wheel, same(jausmuRatas));
    expect(find.byType(IconButton), findsNWidgets(2));
    expect(find.byTooltip('Nustatymai'), findsOneWidget);
    expect(find.byTooltip('Kaip naudotis'), findsOneWidget);
  });

  test('a wheel or colours kept by an older version are dropped once; the '
      'rest stays', () async {
    SharedPreferences.setMockInitialValues({
      'selectedImage': 1, // v1.0.0: the Plutchik picture
      'wheel_id': 'plutchik', // while the app had four wheels
      'theme_mode': 'light', // test builds before 2026-11-26
      'word_form': 'feminine',
      'launch_count': 7,
    });
    final store = await PrefsSettingsStore.load();
    expect(store.themeMode, isNull, reason: 'the colours follow the phone');
    expect(store.wordForm, WordForm.feminine);
    expect(store.launchCount, 7);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {'word_form', 'launch_count'});

    await store.setThemeMode(ThemeMode.dark);
    final again = await PrefsSettingsStore.load();
    expect(again.themeMode, ThemeMode.dark, reason: 'a new choice stays');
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

  testWidgets('settings and help side by side at the bottom right, under the '
      'thumb: level, a little in from the edge, help the larger one', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.pumpAndSettle();
    final gear = tester.getRect(find.byTooltip('Nustatymai'));
    final help = tester.getRect(find.byTooltip('Kaip naudotis'));
    expect(402 - help.right, inInclusiveRange(20, 32), reason: 'from the edge');
    expect(help.left - gear.right, inInclusiveRange(8, 16), reason: 'the gap');
    expect(gear.left, greaterThan(402 / 2), reason: 'both in the right half');
    expect(gear.center.dy, closeTo(help.center.dy, 1));
    expect(gear.width, lessThan(help.width));
    expect(gear.width, greaterThanOrEqualTo(48), reason: 'still easy to tap');
    expect(gear.center.dy, greaterThan(780), reason: 'at the bottom');
    expect(
      find.descendant(
        of: find.byTooltip('Kaip naudotis'),
        matching: find.byType(GuideIcon),
      ),
      findsOneWidget,
    );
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
    final hint = appWheel.hint;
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

  Matrix4 zoomOf(WidgetTester tester) => tester
      .widget<InteractiveViewer>(find.byType(InteractiveViewer))
      .transformationController!
      .value;

  double questionOpacity(WidgetTester tester) => tester
      .widget<AnimatedOpacity>(
        find
            .ancestor(
              of: find.text('Kaip dabar jautiesi?').last,
              matching: find.byType(AnimatedOpacity),
            )
            .first,
      )
      .opacity;

  // Seen on a Pixel 10 with large phone text (2027-01-01): the zoomed wheel
  // was cut to a square under the question and could not be moved up or down.
  for (final scale in [1.0, 1.5, 1.8, 2.0, 3.1]) {
    testWidgets('phone text at $scale: the zoomed wheel has the whole screen '
        'and follows one finger', (tester) async {
      const screen = Size(411, 923);
      await pumpApp(tester, size: screen, textScale: scale);
      await tester.pumpAndSettle();
      final wheel = tester.getCenter(find.byType(WheelTargets));
      expect(
        tester.getRect(find.byType(InteractiveViewer)),
        Offset.zero & screen,
      );

      await pinchOpen(tester, wheel);
      expect(zoomOf(tester).getMaxScaleOnAxis(), greaterThan(2));
      expect(questionOpacity(tester), 0);

      for (final by in const [Offset(0, -120), Offset(-120, 0)]) {
        final before = zoomOf(tester).getTranslation();
        await tester.timedDragFrom(
          wheel,
          by,
          const Duration(milliseconds: 400),
        );
        await tester.pumpAndSettle();
        final moved = zoomOf(tester).getTranslation() - before;
        expect(moved.x, closeTo(by.dx, 15), reason: 'dragged by $by');
        expect(moved.y, closeTo(by.dy, 15), reason: 'dragged by $by');
      }
    });
  }

  for (final (name, screen) in const [
    ('a phone', Size(411, 923)),
    ('a small phone', Size(375, 667)),
    ('a very small phone', Size(320, 568)),
    ('a phone on its side', Size(923, 411)),
    ('a small phone on its side', Size(667, 375)),
    ('half of a split screen', Size(411, 400)),
  ]) {
    for (final scale in [1.0, 2.0, 3.1]) {
      testWidgets('on $name with text at $scale the whole wheel shows, clear '
          'of the question and the buttons', (tester) async {
        await pumpApp(tester, size: screen, textScale: scale);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final wheel = tester.getRect(find.byType(WheelTargets));
        expect(wheel.width, greaterThan(180));
        final question = tester.getRect(
          find.ancestor(
            of: find.text('Kaip dabar jautiesi?').last,
            matching: find.byType(SelectionArea),
          ),
        );
        expect(wheel.overlaps(question), isFalse, reason: '$wheel $question');

        for (final name in ['Nustatymai', 'Kaip naudotis']) {
          final button = tester.getRect(find.byTooltip(name));
          expect(
            (Offset.zero & screen).expandToInclude(button),
            Offset.zero & screen,
            reason: '$name is on the screen',
          );
          final nearest = Offset(
            wheel.center.dx.clamp(button.left, button.right),
            wheel.center.dy.clamp(button.top, button.bottom),
          );
          expect(
            (nearest - wheel.center).distance,
            greaterThan(wheel.width / 2),
            reason: '$name covers no word',
          );
        }
      });
    }
  }

  // Owner's request (2027-01-01): a strip under the zoomed wheel stayed
  // empty, above the phone's home bar.
  for (final (name, screen, bars) in const [
    ('an iPhone', Size(402, 874), iPhoneBars),
    (
      'an iPhone on its side',
      Size(874, 402),
      EdgeInsets.fromLTRB(62, 20, 62, 20),
    ),
    (
      'an Android phone with three buttons',
      Size(411, 923),
      EdgeInsets.only(top: 52, bottom: 48),
    ),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('on $name with text at $scale the zoomed wheel has every '
          'edge; the whole one, the question and the buttons keep clear of '
          "the phone's own bars", (tester) async {
        await pumpApp(tester, size: screen, bars: bars, textScale: scale);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final whole = Offset.zero & screen;
        final clear = bars.deflateRect(whole);
        final wheel = find.byType(WheelTargets);
        final question = find.ancestor(
          of: find.text('Kaip dabar jautiesi?').last,
          matching: find.byType(SelectionArea),
        );
        for (final part in [
          wheel,
          question,
          find.byTooltip('Nustatymai'),
          find.byTooltip('Kaip naudotis'),
          find.byType(PinchHint),
        ]) {
          final rect = tester.getRect(part);
          expect(clear.expandToInclude(rect), clear, reason: '$part');
        }

        // Nothing smaller than the screen cuts the zoomed wheel off, and it
        // runs on past the bottom.
        expect(tester.getRect(find.byType(InteractiveViewer)), whole);
        await pinchOpen(tester, tester.getCenter(wheel));
        final zoomed = tester.getRect(wheel);
        expect(zoomed.bottom, greaterThan(whole.bottom));
        expect(zoomed.top, lessThan(clear.top));
        expect(zoomed.left, lessThan(whole.left));
      });
    }
  }

  testWidgets("the phone's own bars are see-through, with icons that show on "
      'the page', (tester) async {
    for (final page in Brightness.values) {
      await pumpApp(tester, brightness: page, bars: iPhoneBars);
      await tester.pumpAndSettle();
      final icons = page == Brightness.dark
          ? Brightness.light
          : Brightness.dark;
      final style = SystemChrome.latestStyle!;
      expect(style.statusBarIconBrightness, icons);
      expect(style.systemNavigationBarIconBrightness, icons);
      expect(style.systemNavigationBarColor!.a, 0);
      expect(style.systemNavigationBarContrastEnforced, isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('zoomed, turned on its side and back: the wheel is whole and '
      'the question is there', (tester) async {
    await pumpApp(tester);
    await tester.pumpAndSettle();
    await pinchOpen(tester, tester.getCenter(find.byType(WheelTargets)));
    expect(questionOpacity(tester), 0);
    for (final screen in const [Size(874, 402), Size(402, 874)]) {
      tester.view.physicalSize = screen * 3;
      await tester.pumpAndSettle();
      expect(zoomOf(tester).getMaxScaleOnAxis(), 1);
      expect(questionOpacity(tester), 1);
    }
  });
}
