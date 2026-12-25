import 'package:flutter/material.dart';

/// Colour roles. Read with `context.blob`.
///
/// Stickers bring the colour, so chrome is ink on paper plus one gradient.
@immutable
class BlobTokens extends ThemeExtension<BlobTokens> {
  const BlobTokens({
    required this.paper,
    required this.ink,
    required this.surface,
    required this.surfaceHigh,
    required this.secondary,
    required this.divider,
    required this.pinkText,
    required this.danger,
    required this.onDanger,
    required this.success,
  });

  // From the logo.
  static const pink = Color(0xFFFF2E7A);
  static const coral = Color(0xFFFF5F52);
  static const gold = Color(0xFFFDAF26);

  /// Vivid fill. Labels on it are [onGradient]: white fails contrast here.
  static const gradient = LinearGradient(
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
    colors: [pink, coral, gold],
  );
  static const onGradient = Color(0xFF250621);

  static const light = BlobTokens(
    paper: Color(0xFFFFFFFF),
    ink: Color(0xFF000000),
    surface: Color(0xFFF3F3F3),
    surfaceHigh: Color(0xFFE6E6E6),
    secondary: Color(0xFF595959),
    divider: Color(0x1F000000),
    // Brand pink is 3.55:1 on white. This one passes for small text.
    pinkText: Color(0xFFC81458),
    danger: Color(0xFFB3261E),
    onDanger: Color(0xFFFFFFFF),
    success: Color(0xFF1E7A36),
  );

  static const dark = BlobTokens(
    paper: Color(0xFF000000),
    ink: Color(0xFFFFFFFF),
    surface: Color(0xFF1A1A1A),
    surfaceHigh: Color(0xFF2E2E2E),
    secondary: Color(0xFFB3B3B3),
    divider: Color(0x33FFFFFF),
    pinkText: Color(0xFFFF6FA3),
    danger: Color(0xFFFF8A80),
    onDanger: Color(0xFF000000),
    success: Color(0xFF6FD68A),
  );

  final Color paper;
  final Color ink;
  final Color surface;
  final Color surfaceHigh;
  final Color secondary;
  final Color divider;
  final Color pinkText;
  final Color danger;
  final Color onDanger;
  final Color success;

  @override
  BlobTokens copyWith() => this;

  @override
  BlobTokens lerp(BlobTokens? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return BlobTokens(
      paper: mix(paper, other.paper),
      ink: mix(ink, other.ink),
      surface: mix(surface, other.surface),
      surfaceHigh: mix(surfaceHigh, other.surfaceHigh),
      secondary: mix(secondary, other.secondary),
      divider: mix(divider, other.divider),
      pinkText: mix(pinkText, other.pinkText),
      danger: mix(danger, other.danger),
      onDanger: mix(onDanger, other.onDanger),
      success: mix(success, other.success),
    );
  }
}

abstract final class Gap {
  static const double page = 20;
  static const double xs = 4;
  static const double s = 8;
  static const double m = 16;
  static const double l = 24;
  static const double xl = 40;
}

abstract final class Corner {
  static const double card = 28;
  static const double media = 18;
  static const double field = 20;
}

abstract final class Motion {
  static const fast = Duration(milliseconds: 160);
  static const normal = Duration(milliseconds: 260);

  /// Liquid moving from one place to another.
  static const pour = Duration(milliseconds: 460);
  static const curve = Curves.easeOutQuint;

  /// [d], or nothing when the system asks for less motion.
  static Duration of(BuildContext context, Duration d) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : d;
}

extension BlobThemeX on BuildContext {
  BlobTokens get blob => Theme.of(this).extension<BlobTokens>()!;
  TextTheme get text => Theme.of(this).textTheme;
}
