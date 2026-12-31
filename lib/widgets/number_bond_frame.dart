import 'package:flutter/material.dart';

/// A structured quantity display for the number-friends task.
/// Fixed and learner-placed counters use both shape and colour; unfilled cells
/// are neutral, regardless of the target number. No correct answer is supplied
/// to the view. Additional full frames accommodate incorrect overfilling.
class NumberBondFrame extends StatelessWidget {
  const NumberBondFrame({
    super.key,
    required this.target,
    required this.known,
    required this.placed,
  }) : assert(target >= 1 && target <= 20),
       assert(known >= 0 && known <= target),
       assert(placed >= 0 && placed <= target);

  final int target;
  final int known;
  final int placed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final total = known + placed;
    final needed = total > target ? total : target;
    final frameCount = (needed + 9) ~/ 10;
    return Semantics(
      label: 'Punktefeld: $known vorgegeben, $placed selbst gelegt',
      child: ExcludeSemantics(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 240),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var frame = 0; frame < frameCount; frame++) ...[
                  if (frame > 0) const SizedBox(height: 8),
                  Container(
                    key: ValueKey('number-bond-frame-$frame'),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      border: Border.all(color: colors.outline),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Column(
                      children: [
                        for (var row = 0; row < 2; row++)
                          Row(
                            key: ValueKey('number-bond-row-$frame-$row'),
                            children: [
                              for (var col = 0; col < 5; col++)
                                Expanded(
                                  child: AspectRatio(
                                    aspectRatio: 1.18,
                                    child: _cell(
                                      context,
                                      frame * 10 + row * 5 + col,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _cell(BuildContext context, int index) {
    final colors = Theme.of(context).colorScheme;
    final fixed = index < known;
    final added = !fixed && index < known + placed;
    final state = fixed ? 'known' : added ? 'placed' : 'empty';
    return DecoratedBox(
      key: ValueKey('number-bond-cell-$index-$state'),
      decoration: BoxDecoration(
        border: Border.all(color: colors.outline.withValues(alpha: .75)),
      ),
      child: FractionallySizedBox(
        widthFactor: .6,
        heightFactor: .6,
        child: fixed || added
            ? DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  // Shape/fill alone distinguishes the two kinds in grayscale.
                  color: fixed ? colors.onSurface : Colors.transparent,
                  border: added
                      ? Border.all(color: colors.primary, width: 3)
                      : null,
                ),
              )
            : const SizedBox.shrink(),
      ),
    );
  }
}
