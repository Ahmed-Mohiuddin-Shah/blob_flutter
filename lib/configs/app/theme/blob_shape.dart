import 'dart:ui';

import 'package:flutter/material.dart';

/// Organic blob outline: a rounded box with eight independent corner radii,
/// like CSS `border-radius: 42% 58% 61% 39% / 48% 41% 59% 52%`. Any two blobs
/// morph into each other.
class BlobBorder extends OutlinedBorder {
  const BlobBorder(this.radii, {super.side});

  /// Fractions of width (tl, tr, br, bl), then of height (tl, tr, br, bl).
  final List<double> radii;

  static const a = BlobBorder([.42, .58, .61, .39, .48, .41, .59, .52]);
  static const b = BlobBorder([.58, .42, .45, .55, .39, .56, .44, .61]);
  static const c = BlobBorder([.63, .37, .54, .46, .55, .48, .52, .45]);
  static const d = BlobBorder([.37, .63, .43, .57, .43, .62, .38, .57]);
  static const variants = [a, b, c, d];

  /// Same id, same shape, every time.
  static BlobBorder of(Object id, {int shift = 0}) =>
      variants[('$id'.codeUnits.fold(0, (sum, c) => sum + c) + shift) %
          variants.length];

  RRect _rrect(Rect r) {
    Radius at(int i) =>
        Radius.elliptical(r.width * radii[i], r.height * radii[i + 4]);
    return RRect.fromRectAndCorners(
      r,
      topLeft: at(0),
      topRight: at(1),
      bottomRight: at(2),
      bottomLeft: at(3),
    );
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_rrect(rect));

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_rrect(rect).deflate(side.strokeInset));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    canvas.drawRRect(_rrect(rect).deflate(side.width / 2), side.toPaint());
  }

  BlobBorder _lerp(BlobBorder to, double t) => BlobBorder([
    for (var i = 0; i < 8; i++) lerpDouble(radii[i], to.radii[i], t)!,
  ], side: BorderSide.lerp(side, to.side, t));

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) =>
      a is BlobBorder ? a._lerp(this, t) : super.lerpFrom(a, t);

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) =>
      b is BlobBorder ? _lerp(b, t) : super.lerpTo(b, t);

  @override
  BlobBorder copyWith({BorderSide? side}) =>
      BlobBorder(radii, side: side ?? this.side);

  @override
  BlobBorder scale(double t) => BlobBorder(radii, side: side.scale(t));

  @override
  bool operator ==(Object other) =>
      other is BlobBorder &&
      other.side == side &&
      Iterable<int>.generate(8).every((i) => other.radii[i] == radii[i]);

  @override
  int get hashCode => Object.hash(side, Object.hashAll(radii));
}
