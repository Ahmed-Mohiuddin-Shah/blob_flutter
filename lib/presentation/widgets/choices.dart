import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/presentation/widgets/blob_motion.dart';
import 'package:blob_flutter/presentation/widgets/name_text.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

typedef Choice<T> = ({T value, String label});

/// Zune pivot: sibling pages as big words. The current one is ink, the rest
/// wait in grey.
class PivotRow<T> extends StatelessWidget {
  const PivotRow({
    super.key,
    required this.choices,
    required this.value,
    required this.onChanged,
  });

  final List<Choice<T>> choices;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: Gap.page - 8),
    child: Row(
      children: [
        for (final c in choices)
          Semantics(
            button: true,
            selected: c.value == value,
            inMutuallyExclusiveGroup: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => onChanged(c.value),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: AnimatedDefaultTextStyle(
                  duration: Motion.of(context, Motion.normal),
                  curve: Motion.curve,
                  style: context.text.headlineMedium!.copyWith(
                    color: c.value == value
                        ? context.blob.ink
                        : context.blob.secondary,
                    fontWeight: c.value == value
                        ? FontWeight.w600
                        : FontWeight.w300,
                  ),
                  child: Text(c.label.toLowerCase()),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Filter pills. One is always on, and its ink pours into the next one.
class PillRow<T> extends StatefulWidget {
  const PillRow({
    super.key,
    required this.choices,
    required this.value,
    required this.onChanged,
    this.wrap = false,
  });

  final List<Choice<T>> choices;
  final T value;
  final ValueChanged<T> onChanged;

  /// Wrap onto more lines instead of scrolling. For forms.
  final bool wrap;

  @override
  State<PillRow<T>> createState() => _PillRowState<T>();
}

class _PillRowState<T> extends State<PillRow<T>> {
  final _row = GlobalKey();
  final _places = <T, GlobalKey>{};

  /// Where the pills are. Until this is known they draw their own background.
  final _laidOut = ValueNotifier<({Size size, Map<T, Rect> pills})?>(null);

  @override
  void dispose() {
    _laidOut.dispose();
    super.dispose();
  }

  void _measure(Duration _) {
    final row = _row.currentContext?.findRenderObject();
    if (!mounted || row is! RenderBox || !row.hasSize) return;
    final pills = <T, Rect>{};
    for (final c in widget.choices) {
      final box = _places[c.value]?.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return;
      pills[c.value] = box.localToGlobal(Offset.zero, ancestor: row) & box.size;
    }
    final last = _laidOut.value;
    if (last == null ||
        last.size != row.size ||
        !mapEquals(last.pills, pills)) {
      _laidOut.value = (size: row.size, pills: pills);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Both can move the pills.
    MediaQuery.sizeOf(context);
    MediaQuery.textScalerOf(context);
    WidgetsBinding.instance.addPostFrameCallback(_measure);
    final t = context.blob;
    final row = ValueListenableBuilder(
      valueListenable: _laidOut,
      builder: (context, at, _) {
        final measured =
            at != null &&
            widget.choices.every((c) => at.pills.containsKey(c.value));
        final pills = [
          for (final c in widget.choices)
            BlobPill(
              key: _places.putIfAbsent(c.value, GlobalKey.new),
              label: c.label,
              selected: c.value == widget.value,
              exclusive: true,
              bare: measured,
              onTap: () => widget.onChanged(c.value),
            ),
        ];
        return Stack(
          clipBehavior: Clip.none,
          children: [
            if (measured) ...[
              for (final r in at.pills.values)
                Positioned.fromRect(
                  rect: r,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      shape: const StadiumBorder(),
                      color: t.surface,
                    ),
                  ),
                ),
              Positioned(
                left: 0,
                top: 0,
                child: LiquidMarker(
                  size: at.size,
                  target: at.pills[widget.value],
                  color: t.ink,
                ),
              ),
            ],
            KeyedSubtree(
              key: _row,
              child: widget.wrap
                  ? Wrap(spacing: 8, runSpacing: 8, children: pills)
                  : Row(spacing: 8, children: pills),
            ),
          ],
        );
      },
    );
    if (widget.wrap) return row;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: Gap.page),
      child: row,
    );
  }
}

class BlobPill extends StatelessWidget {
  const BlobPill({
    super.key,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.exclusive = false,
    this.bare = false,
    this.leading,
    this.trailing,
  });

  final String label;
  final VoidCallback? onTap;
  final bool selected;
  final bool exclusive;

  /// The row behind it draws the background.
  final bool bare;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = context.blob;
    final ink = selected ? t.paper : t.ink;
    return Semantics(
      button: true,
      selected: exclusive ? selected : null,
      inMutuallyExclusiveGroup: exclusive,
      child: AnimatedContainer(
        duration: Motion.of(context, Motion.fast),
        decoration: ShapeDecoration(
          shape: const StadiumBorder(),
          color: bare
              ? Colors.transparent
              : selected
              ? t.ink
              : t.surface,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (leading != null) ...[
                      leading!,
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: NameText(
                        label,
                        maxLines: 1,
                        style: context.text.labelMedium!.copyWith(color: ink),
                      ),
                    ),
                    if (trailing != null) ...[
                      const SizedBox(width: 6),
                      trailing!,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
