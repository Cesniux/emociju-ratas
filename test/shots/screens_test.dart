@Tags(['shots'])
library;

import 'package:emociju_ratas/state/settings_store.dart';
import 'package:emociju_ratas/ui/how_to_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

/// Renders the main screens with the real fonts into .context/shots/ for the
/// design and accessibility review.
void main() {
  Future<void> shot(WidgetTester tester, String name) async {
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../.context/shots/$name.png'),
    );
  }

  testWidgets('home', (tester) async {
    await pumpApp(
      tester,
      store: MemorySettingsStore(pinchHints: 3),
      pixelRatio: 2,
      bars: iPhoneBars,
    );
    await shot(tester, '10-home');
  });

  testWidgets('home on an opening without the hint', (tester) async {
    await pumpApp(
      tester,
      store: MemorySettingsStore(launchCount: 1, pinchHints: 3),
      pixelRatio: 2,
    );
    await shot(tester, '12-home-no-hint');
  });

  testWidgets('home dark', (tester) async {
    await pumpApp(
      tester,
      store: MemorySettingsStore(pinchHints: 3),
      brightness: Brightness.dark,
      pixelRatio: 2,
      bars: iPhoneBars,
    );
    await shot(tester, '11-home-dark');
  });

  testWidgets('first opening: how to zoom with two fingers', (tester) async {
    await pumpApp(tester, pixelRatio: 2);
    await shot(tester, '13-home-pinch-hint');
  });

  testWidgets('zoomed in: the question steps aside, the wheel has every edge '
      'of the screen', (tester) async {
    await pumpApp(tester, pixelRatio: 2, bars: iPhoneBars);
    await tester.pumpAndSettle();
    final viewer = tester.widget<InteractiveViewer>(
      find.byType(InteractiveViewer),
    );
    viewer.transformationController!.value = Matrix4.diagonal3Values(
      2.2,
      2.2,
      1,
    )..setTranslationRaw(-300, -500, 0);
    await shot(tester, '22-home-zoomed');
  });

  testWidgets('settings', (tester) async {
    await pumpApp(tester, pixelRatio: 2);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Nustatymai'));
    await shot(tester, '31-settings');
  });

  testWidgets('how to use', (tester) async {
    await pumpApp(tester, pixelRatio: 2);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kaip naudotis'));
    await shot(tester, '40-how-to-top');
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -700));
    await shot(tester, '41-how-to-help');
    await tester.ensureVisible(find.text('Šaltiniai'));
    await tester.pumpAndSettle();
    await shot(tester, '42-how-to-folds');
    await tester.tap(find.text('Apie programėlę'));
    await tester.pumpAndSettle();
    await shot(tester, '43-how-to-about');
    await tester.ensureVisible(find.text('Šaltiniai'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Šaltiniai'));
    await tester.pumpAndSettle();
    await shot(tester, '44-how-to-sources');
  });

  testWidgets('why the wheel can help: six folded chapters', (tester) async {
    await pumpApp(tester, pixelRatio: 2);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kaip naudotis'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(WhyTile));
    await tester.tap(find.byType(WhyTile));
    await shot(tester, '45-why-top');
    await tester.tap(find.text('Kodėl verta pavadinti jausmą'));
    await shot(tester, '46-why-open');
    await tester.ensureVisible(find.text('Iš kur atsirado šis ratas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Iš kur atsirado šis ratas'));
    await shot(tester, '47-why-wheel');
  });

  testWidgets('tablet', (tester) async {
    await pumpApp(tester, size: const Size(820, 1180), pixelRatio: 1.5);
    await shot(tester, '50-tablet');
  });

  testWidgets('phone on its side', (tester) async {
    await pumpApp(
      tester,
      size: const Size(874, 402),
      pixelRatio: 2,
      bars: const EdgeInsets.fromLTRB(62, 20, 62, 20),
    );
    await shot(tester, '52-landscape');
  });

  testWidgets('small phone, large text', (tester) async {
    await pumpApp(
      tester,
      size: const Size(375, 667),
      textScale: 1.6,
      pixelRatio: 2,
    );
    await shot(tester, '51-small-large-text');
  });

  testWidgets('large text, zoomed in: the wheel is not cut off', (
    tester,
  ) async {
    await pumpApp(
      tester,
      size: const Size(411, 923),
      textScale: 1.8,
      pixelRatio: 2,
    );
    await tester.pumpAndSettle();
    await pinchOpen(tester, const Offset(205, 480));
    await shot(tester, '53-large-text-zoomed');
  });
}
