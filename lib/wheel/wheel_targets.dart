import 'package:flutter/rendering.dart' show OrdinalSortKey;
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/widgets.dart';

import '../copy/strings.dart';
import 'wheel_layout.dart';

/// The painted words, read aloud: one screen-reader node per word, in
/// clockwise order. The wheel is for looking, so nothing here is a button;
/// each word offers "Kopijuoti", like holding a finger on it.
class WheelTargets extends StatelessWidget {
  const WheelTargets({super.key, required this.layout, this.onCopy});

  final WheelLayout layout;

  /// Copies the word with this feeling id.
  final ValueChanged<String>? onCopy;

  static const _copy = CustomSemanticsAction(label: S.copy);

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        for (final t in layout.semanticTargets)
          Positioned.fromRect(
            rect: t.rect,
            child: Semantics(
              label: t.label,
              sortKey: OrdinalSortKey(t.order.toDouble()),
              customSemanticsActions: onCopy == null
                  ? null
                  : {_copy: () => onCopy!(t.feelingId)},
              child: const SizedBox.expand(),
            ),
          ),
      ],
    );
  }
}
