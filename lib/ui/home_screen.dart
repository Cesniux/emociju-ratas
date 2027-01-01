import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../copy/strings.dart';
import '../data/wheels.dart';
import '../state/app_scope.dart';
import '../theme/colors.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../wheel/wheel_view.dart';
import 'guide_icon.dart';
import 'how_to_screen.dart';
import 'settings_sheet.dart';

/// Home is the wheel, for looking. The question sits on top and steps aside
/// while the wheel is zoomed in, and the wheel then has every edge of the
/// screen. Settings and help wait side by side at the bottom right, under the
/// right thumb. On the first openings a small card shows how to zoom with two
/// fingers.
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

  /// Room the whole wheel keeps, however large the phone's text is.
  static const double _wheelLeast = 220;

  /// Width of the question and the buttons beside the wheel, on a phone
  /// turned on its side.
  static const double _besideWidth = 340;

  /// The phone's own bars are see-through, with icons that show on the page:
  /// a zoomed wheel runs under them. Without `contrastEnforced: false`
  /// Android lays a pale strip under its three buttons.
  static SystemUiOverlayStyle _barsOn(Brightness page) {
    final dark = page == Brightness.dark;
    final style = dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;
    return style.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: dark
          ? Brightness.light
          : Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    );
  }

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
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _barsOn(c.brightness),
      child: Scaffold(
        body: Listener(
          onPointerDown: (_) => _hidePinchHint(),
          child: _screen(scope),
        ),
      ),
    );
  }

  /// One layout for every text size and both ways up: the wheel has the
  /// whole screen, to its very edges, and the rest lies over it, clear of the
  /// phone's own bars. So nothing ever cuts a zoomed wheel off.
  Widget _screen(AppScope scope) {
    return ListenableBuilder(
      listenable: scope.settings,
      builder: (context, _) {
        final hint = scope.settings.showHint;
        final motion = Motion.of(context);
        final bars = MediaQuery.paddingOf(context);

        return LayoutBuilder(
          builder: (context, box) {
            final space = bars.deflateSize(box.biggest);
            final beside =
                space.width > space.height &&
                space.height < 600 &&
                space.width - _besideWidth >= _wheelLeast;
            final headingMax = beside
                ? space.height - _Buttons.height
                : math.max(
                    space.height - _Buttons.height - _wheelLeast,
                    space.height / 3,
                  );
            return Stack(
              children: [
                Positioned.fill(
                  child: WheelView(
                    key: HomeScreen.wheelKey,
                    wheel: appWheel,
                    form: scope.settings.wordForm,
                    zoom: _zoom,
                    inset: bars,
                    coverTop: beside
                        ? null
                        : _Heading(
                            hint: hint,
                            maxHeight: headingMax,
                            ghost: true,
                          ),
                    coverRight: beside ? _besideWidth : 0,
                    coverBottomRight: beside
                        ? Size.zero
                        : const Size(_Buttons.width, _Buttons.height),
                  ),
                ),
                Positioned.fill(
                  child: Padding(
                    padding: bars,
                    child: Stack(
                      children: [
                        Positioned(
                          top: 0,
                          left: beside ? space.width - _besideWidth : 0,
                          right: 0,
                          child: _StepsAside(
                            zoom: _zoom,
                            child: _Heading(hint: hint, maxHeight: headingMax),
                          ),
                        ),
                        const Positioned(
                          right: 0,
                          bottom: 0,
                          child: _Buttons(),
                        ),
                        Positioned(
                          top: 0,
                          left: Space.l,
                          right: Space.l,
                          bottom: _Buttons.height + Space.s,
                          child: AnimatedSwitcher(
                            duration: motion.short,
                            switchInCurve: Motion.ease,
                            switchOutCurve: Motion.ease,
                            child: (_pinchHint ?? false)
                                ? Align(
                                    alignment: Alignment.bottomCenter,
                                    // Very large text on a low screen gets
                                    // smaller rather than cut off.
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: SizedBox(
                                        width: math.min(
                                          PinchHint.width,
                                          space.width - 2 * Space.l,
                                        ),
                                        child: const PinchHint(),
                                      ),
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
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
  const _Heading({
    required this.hint,
    required this.maxHeight,
    this.ghost = false,
  });

  /// Whether the wheel's hint shows under the question (not every time the
  /// app opens, see `AppSettings.showHint`).
  final bool hint;

  /// The most room it takes. Very large text on a small phone scrolls in
  /// here instead of pushing the wheel off the screen.
  final double maxHeight;

  /// A see-through stand-in that only takes the same room.
  final bool ghost;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final heading = ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: SingleChildScrollView(
        primary: false,
        // A pinch that starts beside the words still reaches the wheel.
        hitTestBehavior: HitTestBehavior.translucent,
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
                appWheel.hint,
                style: text.bodyMedium?.copyWith(color: c.inkMuted),
              ),
            ],
          ],
        ),
      ),
    );
    return ghost ? heading : SelectionArea(child: heading);
  }
}

/// Settings and, a little larger, "Kaip naudotis", side by side at the bottom
/// right, where the right thumb rests. A little in from the edge: a thumb
/// reaches that more easily than the corner itself.
class _Buttons extends StatelessWidget {
  const _Buttons();

  static const double _settings = Sizes.minTarget;
  static const double _help = 56;
  static const double _gap = Space.m;
  static const double _margin = Space.s;
  static const double _right = Space.xl;

  static const double width = _margin + _settings + _gap + _help + _right;
  static const double height = _help + 2 * _margin;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(_margin, _margin, _right, _margin),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _RoundButton(
            size: _settings,
            tooltip: S.settings,
            onPressed: () => showSettings(context),
            icon: const Icon(Icons.settings_outlined, size: 22),
          ),
          const SizedBox(width: _gap),
          _RoundButton(
            size: _help,
            tooltip: S.howToUse,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const HowToScreen()),
            ),
            icon: const GuideIcon(),
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.size,
    required this.tooltip,
    required this.onPressed,
    required this.icon,
  });

  final double size;
  final String tooltip;
  final VoidCallback onPressed;
  final Widget icon;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return IconButton.outlined(
      tooltip: tooltip,
      constraints: BoxConstraints.tightFor(width: size, height: size),
      style: IconButton.styleFrom(
        backgroundColor: c.surface,
        foregroundColor: c.ink,
        side: BorderSide(color: c.outline),
      ),
      onPressed: onPressed,
      icon: icon,
    );
  }
}

/// "Priartink ratą dviem pirštais": a small card low over the wheel. The
/// two fingers breathe open three times, then rest (still under reduced
/// motion). It never catches a touch, and screen readers skip it: they
/// reach every word without zooming.
class PinchHint extends StatefulWidget {
  const PinchHint({super.key});

  /// As wide as it gets, on a wide screen.
  static const double width = 420;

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
