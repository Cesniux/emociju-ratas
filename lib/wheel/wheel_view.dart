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
/// height of a tall phone, not only a square.
class WheelView extends StatefulWidget {
  const WheelView({
    super.key,
    required this.wheel,
    required this.form,
    this.maxSide = Sizes.wheelMax,
    this.zoom,
    this.coverTop,
    this.coverBottomRight = Size.zero,
    this.coverBottomLeft = Size.zero,
  });

  final WheelModel wheel;
  final WordForm form;
  final double maxSide;

  /// A see-through copy of what lies over the top of the wheel's area at
  /// full view (the question and hint). It takes the same room, so the whole
  /// wheel starts below it, while a zoomed wheel can use the full height.
  final Widget? coverTop;

  /// Buttons over the bottom right corner: the full wheel moves up so it
  /// never runs under them.
  final Size coverBottomRight;

  /// The button over the bottom left corner (settings).
  final Size coverBottomLeft;

  /// Reports whether the wheel is zoomed in.
  final WheelZoom? zoom;

  @override
  State<WheelView> createState() => WheelViewState();
}

class WheelViewState extends State<WheelView> {
  final _controller = TransformationController();

  WheelLayout? _layout;
  Object? _layoutKey;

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
                  Expanded(child: place),
                ],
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
  /// lifted only as much as needed to stay clear of the corner buttons.
  Rect? _placeWheel(Size space) {
    final side = math
        .min(math.min(space.width, space.height), widget.maxSide)
        .floorToDouble();
    if (side < 40) return null;
    final left = ((space.width - side) / 2).floorToDouble();
    var top = ((space.height - side) / 2).floorToDouble();
    final right = widget.coverBottomRight;
    final leftCorner = widget.coverBottomLeft;
    final boxes = [
      if (right != Size.zero)
        Rect.fromLTRB(
          space.width - right.width,
          space.height - right.height,
          space.width,
          space.height,
        ),
      if (leftCorner != Size.zero)
        Rect.fromLTRB(
          0,
          space.height - leftCorner.height,
          leftCorner.width,
          space.height,
        ),
    ];
    if (boxes.isNotEmpty) {
      final r = side / 2;
      bool clear(double t) {
        final c = Offset(left + r, t + r);
        for (final box in boxes) {
          final nearest = Offset(
            c.dx.clamp(box.left, box.right),
            c.dy.clamp(box.top, box.bottom),
          );
          if ((nearest - c).distance < r + 4) return false;
        }
        return true;
      }

      while (top > 0 && !clear(top)) {
        top = math.max(0, top - 2);
      }
    }
    return Rect.fromLTWH(left, top, side, side);
  }
}

/// A small, silent picture of a wheel (wheel menu cards).
class WheelThumbnail extends StatefulWidget {
  const WheelThumbnail({super.key, required this.wheel, this.size = 72});

  final WheelModel wheel;
  final double size;

  @override
  State<WheelThumbnail> createState() => _WheelThumbnailState();
}

class _WheelThumbnailState extends State<WheelThumbnail> {
  WheelLayout? _layout;
  Object? _key;

  @override
  void dispose() {
    _layout?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.settledOf(context);
    final key = (widget.wheel.id, widget.size, colors.brightness);
    if (key != _key) {
      _layout?.dispose();
      _layout = WheelLayout.create(
        widget.wheel,
        side: widget.size,
        colors: colors,
        form: WordForm.masculine,
      );
      _key = key;
    }
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(widget.size),
        painter: _ThumbPainter(_layout!),
      ),
    );
  }
}

class _ThumbPainter extends CustomPainter {
  _ThumbPainter(this.layout);

  final WheelLayout layout;

  @override
  void paint(Canvas canvas, Size size) => layout.paintBase(canvas, 0);

  @override
  bool shouldRepaint(_ThumbPainter oldDelegate) => oldDelegate.layout != layout;
}
