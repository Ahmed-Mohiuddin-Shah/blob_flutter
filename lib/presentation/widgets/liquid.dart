import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:blob_flutter/configs/app/theme/blob_shape.dart';
import 'package:blob_flutter/configs/app/theme/blob_tokens.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:gooey/gooey.dart';
import 'package:metaballs/metaballs.dart';

/// Shapes that stretch and merge like liquid. Only plain coloured blobs do
/// this: pictures and text stay sharp and sit on top.
///
/// The one file that knows the `gooey` and `metaballs` packages.
abstract final class Liquid {
  /// False until the shader is loaded, and for good if this phone can't.
  /// Everything here then draws ordinary shapes.
  static final ready = ValueNotifier(false);

  static Future<void> load() async {
    try {
      await ui.FragmentProgram.fromAsset('packages/gooey/shaders/gooey.frag');
      ready.value = true;
    } catch (e) {
      debugPrint('No liquid effects: $e');
    }
  }
}

/// One drop, in the coordinates of its [LiquidLayer].
typedef Drop = ({Rect rect, double radius});

Drop circleDrop(Offset center, double radius) => (
  rect: Rect.fromCircle(center: center, radius: math.max(radius, .01)),
  radius: radius,
);

/// Up to ten drops that merge where they come close.
class LiquidLayer extends StatelessWidget {
  const LiquidLayer({
    super.key,
    required this.size,
    required this.drops,
    this.stretch = 24,
    this.color,
  });

  final Size size;
  final List<Drop> drops;

  /// How far apart drops still pull at each other.
  final double stretch;

  /// Null means the brand gradient, running across the whole layer.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return IgnorePointer(
      child: SizedBox.fromSize(
        size: size,
        child: ValueListenableBuilder(
          valueListenable: Liquid.ready,
          builder: (context, ready, _) {
            if (!ready) {
              return CustomPaint(painter: _PlainDrops(drops, color, rtl));
            }
            final blobs = Stack(
              clipBehavior: Clip.none,
              children: [
                for (final d in drops)
                  Positioned.fromRect(
                    rect: d.rect,
                    child: GooeyBlob(
                      shape: BlobShape.rounded(d.radius),
                      child: const SizedBox.expand(),
                    ),
                  ),
              ],
            );
            // Zero would divide by zero in the shader.
            final goo = math.max(stretch, .01);
            if (color != null) {
              return GooeyZone(gooiness: goo, color: color!, child: blobs);
            }
            // The shader measures both axes in widths.
            final bottom = 2 * size.height / size.width - 1;
            return GooeyZone.linearGradient(
              gooiness: goo,
              color: BlobTokens.pink,
              secondColor: BlobTokens.coral,
              thirdColor: BlobTokens.gold,
              begin: Alignment(rtl ? 1 : -1, -1),
              end: Alignment(rtl ? -1 : 1, bottom),
              child: blobs,
            );
          },
        ),
      ),
    );
  }
}

class _PlainDrops extends CustomPainter {
  const _PlainDrops(this.drops, this.color, this.rtl);

  final List<Drop> drops;
  final Color? color;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    if (color != null) {
      paint.color = color!;
    } else {
      paint.shader = BlobTokens.gradient.createShader(
        Offset.zero & size,
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      );
    }
    for (final d in drops) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(d.rect, Radius.circular(d.radius)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_PlainDrops old) =>
      !listEquals(old.drops, drops) || old.color != color;
}

/// Marks the current one of several places. On a change it pours from the old
/// place into the new one: the front leaves at once, the rest follows.
class LiquidMarker extends StatefulWidget {
  const LiquidMarker({
    super.key,
    required this.size,
    required this.target,
    this.color,
  });

  final Size size;

  /// Null draws nothing.
  final Rect? target;
  final Color? color;

  @override
  State<LiquidMarker> createState() => _LiquidMarkerState();
}

class _LiquidMarkerState extends State<LiquidMarker>
    with SingleTickerProviderStateMixin {
  late final _pour = AnimationController(
    vsync: this,
    duration: Motion.pour,
    value: 1,
  );
  late Rect? _from = widget.target;

  @override
  void didUpdateWidget(LiquidMarker old) {
    super.didUpdateWidget(old);
    if (old.target == widget.target) return;
    final resized = old.size != widget.size;
    if (old.target == null ||
        widget.target == null ||
        resized ||
        MediaQuery.disableAnimationsOf(context)) {
      _from = widget.target;
      _pour.value = 1;
      return;
    }
    _from = _front(old.target!);
    _pour.forward(from: 0);
  }

  Rect _front(Rect to) =>
      Rect.lerp(_from ?? to, to, Curves.easeOutQuint.transform(_pour.value))!;

  @override
  void dispose() {
    _pour.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final to = widget.target;
    if (to == null) return SizedBox.fromSize(size: widget.size);
    return AnimatedBuilder(
      animation: _pour,
      builder: (context, _) {
        final t = _pour.value;
        final from = _from ?? to;
        final front = _front(to);
        final back = Rect.lerp(
          from,
          to,
          const Interval(.18, 1, curve: Curves.easeInOutCubic).transform(t),
        )!;
        // Thinner in the middle of the way, like a pulled drop.
        final thin = math.sin(math.pi * t);
        Drop drop(Rect r, double by) {
          final d = r.deflate(math.min(r.shortestSide * by * thin, 12));
          return (rect: d, radius: d.shortestSide / 2);
        }

        return LiquidLayer(
          size: widget.size,
          color: widget.color,
          stretch: 34 * thin,
          drops: [
            drop(front, .1),
            if (t < 1) ...[
              drop(back, .22),
              drop(Rect.lerp(front, back, .5)!, .32),
            ],
          ],
        );
      },
    );
  }
}

/// Drops that circle and swallow each other while something loads.
class BlobSpinner extends StatefulWidget {
  const BlobSpinner({super.key, this.size = 40, this.label});

  final double size;
  final String? label;

  @override
  State<BlobSpinner> createState() => _BlobSpinnerState();
}

class _BlobSpinnerState extends State<BlobSpinner>
    with SingleTickerProviderStateMixin {
  late final _turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
    value: .1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context) ? _turn.stop() : _turn.repeat();
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label:
        widget.label ??
        MaterialLocalizations.of(context).refreshIndicatorSemanticLabel,
    liveRegion: true,
    child: AnimatedBuilder(
      animation: _turn,
      builder: (context, _) {
        final s = widget.size;
        final a = _turn.value * math.pi * 2;
        final c = Offset(s / 2, s / 2);
        return LiquidLayer(
          size: Size.square(s),
          stretch: s * .3,
          drops: [
            circleDrop(c, s * (.17 + .03 * math.sin(a * 2))),
            for (var i = 0; i < 3; i++)
              circleDrop(
                c +
                    Offset.fromDirection(
                      a + i * math.pi * 2 / 3,
                      s * (.2 + .13 * math.sin(a * 2 + i * 2.1)),
                    ),
                s * (.12 - .015 * i),
              ),
          ],
        );
      },
    ),
  );
}

/// Pull to refresh: a drop stretches down from the top edge, lets go, and
/// turns into the spinner.
class LiquidRefresh extends StatefulWidget {
  const LiquidRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  State<LiquidRefresh> createState() => _LiquidRefreshState();
}

class _LiquidRefreshState extends State<LiquidRefresh> {
  /// Distance pulled past the top, in pixels.
  final _pull = ValueNotifier(0.0);
  final _status = ValueNotifier<RefreshIndicatorStatus?>(null);

  @override
  void dispose() {
    _pull.dispose();
    _status.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0) return false;
    if (n is ScrollStartNotification || n is ScrollEndNotification) {
      _pull.value = 0;
    } else if (n is OverscrollNotification && n.dragDetails != null) {
      _pull.value = math.max(0, _pull.value - n.overscroll);
    } else if (n is ScrollUpdateNotification) {
      // Bouncing pages move past the edge instead of reporting overscroll.
      final past = n.metrics.minScrollExtent - n.metrics.pixels;
      _pull.value = past > 0
          ? past
          : math.max(0, _pull.value - (n.scrollDelta ?? 0).abs());
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        RefreshIndicator.noSpinner(
          onRefresh: widget.onRefresh,
          onStatusChange: (s) => _status.value = s,
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: widget.child,
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Align(
            alignment: Alignment.topCenter,
            child: ListenableBuilder(
              listenable: Listenable.merge([_pull, _status]),
              builder: (context, _) => switch (_status.value) {
                RefreshIndicatorStatus.snap ||
                RefreshIndicatorStatus.refresh => Padding(
                  padding: EdgeInsets.only(top: top + 28),
                  child: const BlobSpinner(size: 56),
                ),
                RefreshIndicatorStatus.drag ||
                RefreshIndicatorStatus.armed => TweenAnimationBuilder<double>(
                  tween: Tween(end: math.min(_pull.value / 140, 1)),
                  duration: Motion.of(
                    context,
                    const Duration(milliseconds: 90),
                  ),
                  builder: (context, at, _) => LiquidLayer(
                    size: Size(140, top + 100),
                    stretch: 46,
                    drops: [
                      // The edge it hangs from; it thins as the drop leaves.
                      circleDrop(const Offset(70, -18), 34 - 18 * at),
                      circleDrop(
                        Offset(70, -20 + (top + 76) * at),
                        8 + 12 * at,
                      ),
                    ],
                  ),
                ),
                _ => const SizedBox.shrink(),
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Throws drops out of [child] when [on] turns true.
class LiquidBurst extends StatefulWidget {
  const LiquidBurst({super.key, required this.on, required this.child});

  final bool on;
  final Widget child;

  @override
  State<LiquidBurst> createState() => _LiquidBurstState();
}

class _LiquidBurstState extends State<LiquidBurst>
    with SingleTickerProviderStateMixin {
  late final _throw = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
    value: 1,
  );

  @override
  void didUpdateWidget(LiquidBurst old) {
    super.didUpdateWidget(old);
    if (widget.on && !old.on && !MediaQuery.disableAnimationsOf(context)) {
      _throw.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _throw.dispose();
    super.dispose();
  }

  static const _side = 104.0;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    clipBehavior: Clip.none,
    children: [
      Positioned.fill(
        child: OverflowBox(
          maxWidth: _side,
          maxHeight: _side,
          child: AnimatedBuilder(
            animation: _throw,
            builder: (context, _) {
              final t = _throw.value;
              if (t == 1) return const SizedBox.shrink();
              const c = Offset(_side / 2, _side / 2);
              // Out fast, then pulled back in.
              final out = math.sin(math.pi * math.pow(t, .7));
              return LiquidLayer(
                size: const Size.square(_side),
                stretch: 16,
                drops: [
                  circleDrop(c, 17 * (1 - t * t)),
                  for (var i = 0; i < 6; i++)
                    circleDrop(
                      c +
                          Offset.fromDirection(
                            i * math.pi / 3 + .4,
                            (26 + 9.0 * (i % 2)) * out,
                          ),
                      (6.5 - i % 3) * (1 - t),
                    ),
                ],
              );
            },
          ),
        ),
      ),
      widget.child,
    ],
  );
}

/// A blob that grows as finished pieces fall into it.
class LiquidProgress extends StatelessWidget {
  const LiquidProgress({super.key, required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: done.toDouble()),
    duration: Motion.of(context, const Duration(milliseconds: 520)),
    curve: Curves.easeInOutCubic,
    builder: (context, at, _) {
      const size = Size(150, 150);
      const c = Offset(75, 75);
      final left = math.min(total - at.floor(), 9);
      final falling = at - at.floor();
      return LiquidLayer(
        size: size,
        stretch: 26,
        drops: [
          circleDrop(c, 14 + 36 * math.sqrt(total == 0 ? 0 : at / total)),
          for (var i = 0; i < left; i++)
            circleDrop(
              c +
                  Offset.fromDirection(
                    -math.pi / 2 + (at.floor() + i) * math.pi * 2 / 9,
                    i == 0 ? 66 * (1 - falling) : 66,
                  ),
              7,
            ),
        ],
      );
    },
  );
}

/// Big slow drops behind a page's one showpiece. They follow a finger.
class LavaBackdrop extends StatelessWidget {
  const LavaBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return RepaintBoundary(
      child: Metaballs(
        gradient: BlobTokens.gradient,
        metaballs: 14,
        minBallRadius: 46,
        maxBallRadius: 130,
        glowRadius: 0,
        glowIntensity: 0,
        speedMultiplier: .55,
        effect: MetaballsEffect.follow(growthFactor: .4, radius: .6),
        child: child,
      ),
    );
  }
}

/// Opens a page out of the blob that was tapped.
class BlobRevealPage extends Page<void> {
  const BlobRevealPage({super.key, super.name, required this.child});

  final Widget child;

  /// Where the last tapped create button was, on screen.
  static Rect? origin;

  @override
  Route<void> createRoute(BuildContext context) {
    final from = origin;
    origin = null;
    final still = MediaQuery.disableAnimationsOf(context);
    return PageRouteBuilder<void>(
      settings: this,
      transitionDuration: still
          ? Duration.zero
          : const Duration(milliseconds: 460),
      reverseTransitionDuration: still
          ? Duration.zero
          : const Duration(milliseconds: 320),
      pageBuilder: (_, _, _) => child,
      transitionsBuilder: (context, animation, _, page) {
        final size = MediaQuery.sizeOf(context);
        final start =
            from ??
            Rect.fromCircle(
              center: Offset(size.width / 2, size.height),
              radius: 30,
            );
        final curve = CurvedAnimation(
          parent: animation,
          curve: Curves.easeInOutCubicEmphasized,
          reverseCurve: Curves.easeInOutCubic,
        );
        return AnimatedBuilder(
          animation: curve,
          child: page,
          builder: (context, child) {
            final t = curve.value;
            if (t == 1) return child!;
            // Big enough that the blob's round corners leave the screen.
            final reach = size.longestSide * 1.5;
            final end = Rect.fromCenter(
              center: size.center(Offset.zero),
              width: reach * 1.5,
              height: reach * 1.5,
            );
            return ClipPath(
              clipper: _BlobClipper(
                Rect.lerp(start, end, t)!,
                BlobBorder.a.lerpTo(BlobBorder.c, t)! as BlobBorder,
              ),
              child: Stack(
                fit: StackFit.passthrough,
                children: [
                  child!,
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Opacity(
                        opacity: (1 - t * 1.8).clamp(0, 1),
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: BlobTokens.gradient,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _BlobClipper extends CustomClipper<Path> {
  const _BlobClipper(this.rect, this.shape);

  final Rect rect;
  final BlobBorder shape;

  @override
  Path getClip(Size size) => shape.getOuterPath(rect);

  @override
  bool shouldReclip(_BlobClipper old) => old.rect != rect;
}
