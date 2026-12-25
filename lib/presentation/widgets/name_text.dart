import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show Bidi;

/// Text a member wrote: a title, name or handle. It keeps its own reading
/// direction inside a page of the other one, so `@handle` and `…` stay on the
/// right side.
class NameText extends StatelessWidget {
  const NameText(this.data, {super.key, this.style, this.maxLines});

  final String data;
  final TextStyle? style;

  /// Longer names end in `…`.
  final int? maxLines;

  /// Names in large type stop growing here. At 200% a word would be wider than
  /// a phone and break in the middle.
  static const _maxDisplaySize = 56.0;

  @override
  Widget build(BuildContext context) {
    final pageRtl = Directionality.of(context) == TextDirection.rtl;
    final size = style?.fontSize ?? 14;
    final scaler = MediaQuery.textScalerOf(context);
    return Text(
      data,
      style: style,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      textScaler: size < 24
          ? scaler
          : scaler.clamp(
              maxScaleFactor: (_maxDisplaySize / size).clamp(1.0, 2.0),
            ),
      textAlign: pageRtl ? TextAlign.right : TextAlign.left,
      textDirection: Bidi.detectRtlDirectionality(data)
          ? TextDirection.rtl
          : TextDirection.ltr,
    );
  }
}
