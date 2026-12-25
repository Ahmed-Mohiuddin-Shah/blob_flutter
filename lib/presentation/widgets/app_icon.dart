import 'package:blob_flutter/configs/app/theme/blob_tokens.dart';
import 'package:blob_flutter/gen/assets.gen.dart';
import 'package:flutter/material.dart';

export 'package:blob_flutter/gen/assets.gen.dart' show Assets, SvgGenImage;

/// A Lucide icon. Decorative unless [label] is set.
class AppIcon extends StatelessWidget {
  const AppIcon(this.icon, {super.key, this.size = 22, this.color, this.label});

  final SvgGenImage icon;
  final double size;
  final Color? color;
  final String? label;

  @override
  Widget build(BuildContext context) => icon.svg(
    width: size,
    height: size,
    semanticsLabel: label,
    excludeFromSemantics: label == null,
    // Arrows and chevrons point the other way in Urdu.
    matchTextDirection:
        icon == Assets.svgs.lucide.arrowLeft ||
        icon == Assets.svgs.lucide.chevronRight,
    colorFilter: ColorFilter.mode(
      color ?? IconTheme.of(context).color ?? context.blob.ink,
      BlendMode.srcIn,
    ),
  );
}
