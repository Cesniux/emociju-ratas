import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../copy/strings.dart';
import '../data/models.dart';
import '../state/app_scope.dart';
import '../theme/colors.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../wheel/wheel_view.dart';
import 'flower_icon.dart';
import 'how_to_screen.dart';
import 'settings_sheet.dart';
import 'wheel_menu_sheet.dart';

/// Home is the wheel, for looking. The question sits on top and steps aside
/// while the wheel is zoomed in; the round buttons wait at the bottom right,
/// where a right thumb rests. On the first openings a small card shows how
/// to zoom with two fingers.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  static const wheelKey = ValueKey('home-wheel');

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _zoom = WheelZoom();

  /// "Priartink ratą dviem pirštais" is on screen. Null until the settings
  /// are read.
  bool? _pinchHint;
  bool _pinchLearned = false;

  @override
  void initState() {
    super.initState();
    _zoom.addListener(_onZoom);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _pinchHint ??= AppScope.of(context).settings.showPinchHint;
  }

  @override
  void dispose() {
    _zoom.dispose();
    super.dispose();
  }

  /// Zooming once is enough: the hint is not shown again.
  void _onZoom() {
    if (!_zoom.zoomed) return;
    _hidePinchHint();
    final settings = AppScope.of(context).settings;
    if (settings.showPinchHint && !_pinchLearned) {
      _pinchLearned = true;
      settings.pinchLearned();
    }
  }

  /// The first touch anywhere puts the hint away for this opening.
  void _hidePinchHint() {
    if (_pinchHint ?? false) setState(() => _pinchHint = false);
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final c = AppColors.of(context);

    final motion = Motion.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: c.brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: Listener(
          onPointerDown: (_) => _hidePinchHint(),
          child: SafeArea(
            child: Stack(
              children: [
                Positioned.fill(child: _screen(scope)),
                Positioned(
                  left: Space.l,
                  right: Space.l,
                  bottom: _Actions.height + Space.s,
                  child: AnimatedSwitcher(
                    duration: motion.short,
                    switchInCurve: Motion.ease,
                    switchOutCurve: Motion.ease,
                    child: (_pinchHint ?? false)
                        ? const Center(child: PinchHint())
                        : const SizedBox.shrink(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _screen(AppScope scope) {
    return ListenableBuilder(
      listenable: scope.settings,
      builder: (context, _) {
        final wheel = scope.settings.wheel;
        final hint = scope.settings.showHint;
        const actions = _Actions();

        return LayoutBuilder(
          builder: (context, box) {
            final landscape =
                box.maxWidth > box.maxHeight && box.maxHeight < 600;
            if (landscape) {
              return Row(
                children: [
                  Expanded(
                    child: WheelView(
                      key: HomeScreen.wheelKey,
                      wheel: wheel,
                      form: scope.settings.wordForm,
                      zoom: _zoom,
                    ),
                  ),
                  SizedBox(
                    width: 340,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Heading(wheel: wheel, hint: hint),
                        const Spacer(),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const _SettingsButton(),
                            const Spacer(),
                            actions,
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }
            // Very large text on a small phone: let the page scroll
            // rather than squeeze the wheel to nothing.
            final scale = MediaQuery.textScalerOf(context).scale(1);
            if (scale > 1.3) {
              return Stack(
                children: [
                  Positioned.fill(
                    child: ListView(
                      padding: const EdgeInsets.only(
                        bottom: _Actions.height + Space.l,
                      ),
                      children: [
                        _Heading(wheel: wheel, hint: hint),
                        SizedBox(
                          height: box.maxWidth.clamp(200.0, 420.0),
                          child: WheelView(
                            key: HomeScreen.wheelKey,
                            wheel: wheel,
                            form: scope.settings.wordForm,
                            zoom: _zoom,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Positioned(
                    left: 0,
                    bottom: 0,
                    child: _SettingsButton(),
                  ),
                  Positioned(right: 0, bottom: 0, child: actions),
                ],
              );
            }
            return Stack(
              children: [
                Positioned.fill(
                  child: WheelView(
                    key: HomeScreen.wheelKey,
                    wheel: wheel,
                    form: scope.settings.wordForm,
                    zoom: _zoom,
                    coverTop: _Heading(wheel: wheel, hint: hint, ghost: true),
                    coverBottomRight: const Size(
                      _Actions.width,
                      _Actions.height,
                    ),
                    coverBottomLeft: const Size(
                      _SettingsButton.width,
                      _SettingsButton.height,
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: _StepsAside(
                    zoom: _zoom,
                    child: _Heading(wheel: wheel, hint: hint),
                  ),
                ),
                const Positioned(left: 0, bottom: 0, child: _SettingsButton()),
                Positioned(right: 0, bottom: 0, child: actions),
              ],
            );
          },
        );
      },
    );
  }
}

/// Fades its child away while the wheel is zoomed in, so the wheel can use
/// the whole screen, and brings it back when the wheel is whole again.
class _StepsAside extends StatelessWidget {
  const _StepsAside({required this.zoom, required this.child});

  final WheelZoom zoom;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final motion = Motion.of(context);
    return ListenableBuilder(
      listenable: zoom,
      builder: (context, child) => IgnorePointer(
        ignoring: zoom.zoomed,
        child: ExcludeSemantics(
          excluding: zoom.zoomed,
          child: AnimatedOpacity(
            opacity: zoom.zoomed ? 0 : 1,
            duration: motion.medium,
            curve: Motion.ease,
            child: child,
          ),
        ),
      ),
      child: child,
    );
  }
}

/// "Kaip dabar jautiesi?" and, now and then, the wheel's hint.
class _Heading extends StatelessWidget {
  const _Heading({required this.wheel, required this.hint, this.ghost = false});

  final WheelModel wheel;

  /// Whether the wheel's hint shows under the question (not every time the
  /// app opens, see `AppSettings.showHint`).
  final bool hint;

  /// A see-through stand-in that only takes the same room.
  final bool ghost;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final heading = Padding(
      padding: const EdgeInsets.fromLTRB(Space.l, Space.m, Space.l, Space.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            header: true,
            child: Text(S.prompt, style: text.headlineSmall),
          ),
          if (hint) ...[
            const SizedBox(height: 2),
            Text(
              wheel.hint,
              style: text.bodyMedium?.copyWith(color: c.inkMuted),
            ),
          ],
        ],
      ),
    );
    return ghost ? heading : SelectionArea(child: heading);
  }
}

/// Settings, small and out of the way at the bottom left, level with the
/// buttons on the right. It sits a little in from the corner, where a thumb
/// reaches it more easily than right at the edge.
class _SettingsButton extends StatelessWidget {
  const _SettingsButton();

  static const double _size = _Actions._small;
  static const double _margin = _Actions._margin;
  static const double _left = Space.xl;

  /// Lifted so its middle lines up with the flower's.
  static const double _lift = (_Actions._flower - _size) / 2;

  static const double width = _left + _size + _margin;
  static const double height = _size + _lift + 2 * _margin;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        _left,
        _margin,
        _margin,
        _margin + _lift,
      ),
      child: IconButton.outlined(
        tooltip: S.settings,
        iconSize: 22,
        constraints: const BoxConstraints.tightFor(width: _size, height: _size),
        style: IconButton.styleFrom(
          backgroundColor: c.surface,
          foregroundColor: c.ink,
          side: BorderSide(color: c.outline),
        ),
        onPressed: () => showSettings(context),
        icon: const Icon(Icons.settings_outlined),
      ),
    );
  }
}

/// Bottom right, for the right thumb: help, and the flower that changes the
/// wheel in the corner.
class _Actions extends StatelessWidget {
  const _Actions();

  static const double _small = 48;
  static const double _button = 56;
  static const double _flower = 64;
  static const double _gap = Space.m;
  static const double _margin = Space.s;

  /// Room the two buttons take, side by side.
  static const double width = _button + _gap + _flower + 2 * _margin;
  static const double height = _flower + 2 * _margin;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final round = IconButton.styleFrom(
      backgroundColor: c.surface,
      foregroundColor: c.ink,
      side: BorderSide(color: c.outline),
    );
    return Padding(
      padding: const EdgeInsets.all(_margin),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton.outlined(
            tooltip: S.howToUse,
            iconSize: 26,
            constraints: const BoxConstraints.tightFor(
              width: _button,
              height: _button,
            ),
            style: round,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const HowToScreen()),
            ),
            icon: const Icon(Icons.question_mark_rounded),
          ),
          const SizedBox(width: _gap),
          IconButton.outlined(
            tooltip: S.changeWheel,
            constraints: const BoxConstraints.tightFor(
              width: _flower,
              height: _flower,
            ),
            style: round,
            onPressed: () => showWheelMenu(context),
            icon: const FlowerIcon(size: 40),
          ),
        ],
      ),
    );
  }
}

/// "Priartink ratą dviem pirštais": a small card low over the wheel. The
/// two fingers breathe open three times, then rest (still under reduced
/// motion). It never catches a touch, and screen readers skip it: they
/// reach every word without zooming.
class PinchHint extends StatefulWidget {
  const PinchHint({super.key});

  @override
  State<PinchHint> createState() => _PinchHintState();
}

class _PinchHintState extends State<PinchHint>
    with SingleTickerProviderStateMixin {
  /// A short wait, so the wheel is seen first; then three slow breaths.
  static const _wait = 600;
  static const _fade = 400;
  static const _breath = 1500;
  static const _breaths = 3;

  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _wait + _fade + _breaths * _breath),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.of(context).reduced) {
      _clock.value = 1;
    } else if (!_clock.isAnimating && _clock.value == 0) {
      _clock.forward();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final card = Container(
      constraints: const BoxConstraints(maxWidth: 420),
      padding: const EdgeInsets.fromLTRB(Space.m, Space.m, Space.l, Space.m),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: Radii.cardAll,
        border: Border.all(color: c.outline),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF000000).withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.sunken, shape: BoxShape.circle),
            child: AnimatedBuilder(
              animation: _clock,
              builder: (context, child) {
                final ms = _clock.value * _clock.duration!.inMilliseconds;
                final t = (ms - _wait - _fade) / _breath;
                final open = t <= 0 || t >= _breaths
                    ? 0.0
                    : math.pow(math.sin(math.pi * t), 2).toDouble();
                return Transform.scale(scale: 0.92 + 0.2 * open, child: child);
              },
              child: Icon(Icons.pinch_rounded, size: 28, color: c.ink),
            ),
          ),
          const SizedBox(width: Space.m),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(S.pinchTitle, style: text.titleSmall),
                const SizedBox(height: 2),
                Text(
                  S.pinchBody,
                  style: text.bodyMedium?.copyWith(color: c.inkMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return IgnorePointer(
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _clock,
          builder: (context, child) {
            final ms = _clock.value * _clock.duration!.inMilliseconds;
            final shown = ((ms - _wait) / _fade).clamp(0.0, 1.0);
            return Opacity(opacity: Motion.ease.transform(shown), child: child);
          },
          child: card,
        ),
      ),
    );
  }
}
