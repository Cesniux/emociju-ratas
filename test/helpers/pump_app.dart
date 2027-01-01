import 'package:emociju_ratas/main.dart';
import 'package:emociju_ratas/state/settings_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The phone's own edges on an iPhone 17: clock and camera, home bar.
const iPhoneBars = EdgeInsets.only(top: 62, bottom: 34);

/// Pumps the real app on a phone-sized screen (iPhone 17: 402 × 874 dp).
/// [bars] are the phone's own edges.
Future<MemorySettingsStore> pumpApp(
  WidgetTester tester, {
  MemorySettingsStore? store,
  Size size = const Size(402, 874),
  Brightness brightness = Brightness.light,
  double textScale = 1,
  double pixelRatio = 3,
  EdgeInsets bars = EdgeInsets.zero,
}) async {
  tester.view.physicalSize = size * pixelRatio;
  tester.view.devicePixelRatio = pixelRatio;
  tester.view.padding = tester.view.viewPadding = FakeViewPadding(
    left: bars.left * pixelRatio,
    top: bars.top * pixelRatio,
    right: bars.right * pixelRatio,
    bottom: bars.bottom * pixelRatio,
  );
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final s = store ?? MemorySettingsStore();
  await tester.pumpWidget(await bootstrap(store: s));
  return s;
}

/// Two fingers open on the wheel around [at], the way a person zooms in.
Future<void> pinchOpen(WidgetTester tester, Offset at) async {
  const start = Offset(20, 0);
  final a = await tester.startGesture(at - start, pointer: 7);
  final b = await tester.startGesture(at + start, pointer: 8);
  for (var i = 1; i <= 12; i++) {
    final by = Offset(20 + 7.5 * i, 0);
    await a.moveTo(at - by);
    await b.moveTo(at + by);
    await tester.pump(const Duration(milliseconds: 16));
  }
  await a.up();
  await b.up();
  await tester.pumpAndSettle();
}
