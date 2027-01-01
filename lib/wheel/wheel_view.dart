import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../copy/strings.dart';
import '../data/models.dart';
import '../theme/colors.dart';
import '../theme/tokens.dart';
import 'wheel_layout.dart';
import 'wheel_painters.dart';
import 'wheel_targets.dart';

/// Whether the wheel is zoomed in, for the parts of the screen that step
/// aside while it is (the question on top, the pinch hint). There is no
/// button to zoom back out: two fingers pinch the wheel whole again.
class WheelZoom extends ChangeNotifier {
  bool _zoomed = false;

  bool get zoomed => _zoomed;

  void _set(bool value) {
    if (value == _zoomed) return;
    _zoomed = value;
    notifyListeners();
  }
}

/// The wheel, for looking: pinch to read small words, drag to move around.
/// The zoom area fills all the space it gets, so a zoomed wheel can use the
/// whole screen of a tall phone, to every edge, not only a square.
class WheelView extends StatefulWidget {
  const WheelView({
    super.key,
    required this.wheel,
    required this.form,
    this.maxSide = Sizes.wheelMax,
    this.zoom,
    this.inset = EdgeInsets.zero,
    this.coverTop,
    this.coverRight = 0,
    this.coverBottomRight = Size.zero,
  });

  final WheelModel wheel;
  final WordForm form;
  final double maxSide;

  /// The phone's own edges (clock, camera, home bar): the whole wheel keeps
  /// clear of them, a zoomed one runs under them.
  final EdgeInsets inset;

  /// A see-through copy of what lies over the top of the wheel's area at
  /// full view (the question and hint). It takes the same room, so the whole
  /// wheel starts below it, while a zoomed wheel can use the full height.
  final Widget? coverTop;

  /// Width on the right that the full wheel leaves free (the question, on a
  /// phone turned on its side). A zoomed wheel uses it too.
  final double coverRight;

  /// The buttons over the bottom right corner (settings and help): the full
  /// wheel moves up, or gets smaller, so it never runs under them.
  final Size coverBottomRight;

  /// Reports whether the wheel is zoomed in.
  final WheelZoom? zoom;

  @override
  State<WheelView> createState() => WheelViewState();
}

class WheelViewState extends State<WheelView> {
  final _controller = TransformationController();

  WheelLayout? _layout;
  Object? _layoutKey;
  Size? _area;

  /// Current layout (tests and screenshots).
  @visibleForTesting
  WheelLayout? get layout => _layout;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTransform);
  }

  @override
  void didUpdateWidget(WheelView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.wheel.id != widget.wheel.id) {
      _controller.value = Matrix4.identity();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _layout?.dispose();
    super.dispose();
  }

  void _onTransform() {
    widget.zoom?._set(_controller.value.getMaxScaleOnAxis() > 1.02);
  }

  /// A turned phone or a resized window starts again from the whole wheel:
  /// the old zoom would look at some other place.
  void _wholeAfterResize(Size area) {
    if (_area != null && _area != area) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller.value = Matrix4.identity();
      });
    }
    _area = area;
  }

  WheelLayout _layoutFor(double side, AppColors colors, double coreScale) {
    final key = (
      widget.wheel.id,
      side,
      widget.form,
      colors.brightness,
      coreScale,
    );
    if (key != _layoutKey || _layout == null) {
      _layout?.dispose();
      _layout = WheelLayout.create(
        widget.wheel,
        side: side,
        colors: colors,
        form: widget.form,
        coreScale: coreScale,
      );
      _layoutKey = key;
    }
    return _layout!;
  }

  @override
  Widget build(BuildContext context) {
    // Settled colours: the layout is kept, so a passing blend would stay.
    final colors = AppColors.settledOf(context);
    final coreScale = MediaQuery.textScalerOf(
      context,
    ).clamp(minScaleFactor: 1, maxScaleFactor: 1.3).scale(1);

    return LayoutBuilder(
      builder: (context, constraints) {
        final full = Size(constraints.maxWidth, constraints.maxHeight);
        _wholeAfterResize(full);
        final place = LayoutBuilder(
          builder: (context, box) {
            final rect = _placeWheel(box.biggest);
            if (rect == null) return const SizedBox.shrink();
            final layout = _layoutFor(rect.width, colors, coreScale);
            return Stack(
              children: [
                Positioned.fromRect(
                  rect: rect,
                  // Hold a finger on a word to copy it; pinch and drag
                  // still move the wheel.
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    // Screen readers copy word by word (WheelTargets).
                    excludeFromSemantics: true,
                    onLongPressStart: (d) {
                      final id = layout.hitTest(d.localPosition)?.feelingId;
                      if (id != null) copyWord(id);
                    },
                    child: Stack(
                      children: [
                        RepaintBoundary(
                          child: CustomPaint(
                            size: rect.size,
                            isComplex: true,
                            painter: WheelBasePainter(
                              layout: layout,
                              zoomStep: 1,
                            ),
                          ),
                        ),
                        WheelTargets(layout: layout, onCopy: copyWord),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        );
        return SizedBox.fromSize(
          size: full,
          child: InteractiveViewer(
            transformationController: _controller,
            minScale: 1,
            maxScale: 4,
            boundaryMargin: EdgeInsets.zero,
            clipBehavior: Clip.hardEdge,
            child: SizedBox.fromSize(
              size: full,
              child: Padding(
                padding: widget.inset,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.coverTop case final cover?)
                      ExcludeFocus(
                        child: ExcludeSemantics(
                          child: IgnorePointer(
                            child: Opacity(opacity: 0, child: cover),
                          ),
                        ),
                      ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: widget.coverRight),
                        child: place,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Copies a word as it is shown (in the chosen form, lower case) and says
  /// which one, since a copied word on a picture leaves no visible trace.
  @visibleForTesting
  Future<void> copyWord(String feelingId) async {
    final feeling = widget.wheel.feeling(feelingId);
    if (feeling == null) return;
    final word = feeling.word.of(widget.form);
    await Clipboard.setData(ClipboardData(text: word));
    HapticFeedback.selectionClick();
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text('${S.copied}: $word'),
        ),
      );
  }

  /// Where the full wheel goes in [space]: as large as fits, centred, and
  /// lifted only as much as needed to stay clear of the buttons. With no room
  /// left to lift it (large text, a small window) it gets smaller.
  Rect? _placeWheel(Size space) {
    final largest = math
        .min(math.min(space.width, space.height), widget.maxSide)
        .floorToDouble();
    if (largest < 40) return null;
    final cover = widget.coverBottomRight;
    final box = Rect.fromLTRB(
      space.width - cover.width,
      space.height - cover.height,
      space.width,
      space.height,
    );
    Rect at(double side, double top) => Rect.fromLTWH(
      ((space.width - side) / 2).floorToDouble(),
      top,
      side,
      side,
    );
    bool clear(Rect wheel) {
      if (cover == Size.zero) return true;
      final c = wheel.center;
      final nearest = Offset(
        c.dx.clamp(box.left, box.right),
        c.dy.clamp(box.top, box.bottom),
      );
      return (nearest - c).distance >= wheel.width / 2 + 4;
    }

    for (var side = largest; side >= largest / 2; side -= 4) {
      var top = ((space.height - side) / 2).floorToDouble();
      while (top > 0 && !clear(at(side, top))) {
        top = math.max(0, top - 2);
      }
      if (clear(at(side, top))) return at(side, top);
    }
    return at(largest, 0);
  }
}
