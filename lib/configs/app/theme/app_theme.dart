import 'package:blob_flutter/configs/app/theme/blob_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

abstract final class AppTheme {
  static const latin = 'Selawik';
  static const urdu = 'Noto Naskh Arabic';

  /// The clock, battery and navigation buttons, readable on our background.
  static SystemUiOverlayStyle systemBars(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final icons = dark ? Brightness.light : Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarBrightness: brightness,
      statusBarIconBrightness: icons,
      systemNavigationBarColor: dark
          ? BlobTokens.dark.paper
          : BlobTokens.light.paper,
      systemNavigationBarIconBrightness: icons,
    );
  }

  static ThemeData build(Brightness brightness, {bool isUrdu = false}) {
    final dark = brightness == Brightness.dark;
    final t = dark ? BlobTokens.dark : BlobTokens.light;
    final text = _text(t, isUrdu);
    final pill = WidgetStatePropertyAll<OutlinedBorder>(const StadiumBorder());

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      extensions: [t],
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: t.ink,
        onPrimary: t.paper,
        secondary: t.pinkText,
        onSecondary: t.paper,
        error: t.danger,
        onError: t.onDanger,
        surface: t.paper,
        onSurface: t.ink,
        onSurfaceVariant: t.secondary,
        surfaceContainerHighest: t.surfaceHigh,
        surfaceContainerHigh: t.surface,
        surfaceContainer: t.surface,
        outline: t.secondary,
        outlineVariant: t.divider,
      ),
      scaffoldBackgroundColor: t.paper,
      fontFamily: latin,
      fontFamilyFallback: const [urdu],
      textTheme: text,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(systemOverlayStyle: systemBars(brightness)),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: t.pinkText,
        selectionHandleColor: t.pinkText,
        selectionColor: BlobTokens.pink.withValues(alpha: .28),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 16,
        ),
        hintStyle: text.bodyLarge!.copyWith(color: t.secondary),
        errorStyle: text.bodySmall!.copyWith(color: t.danger),
        errorMaxLines: 3,
        border: _field(Colors.transparent),
        enabledBorder: _field(Colors.transparent),
        focusedBorder: _field(t.pinkText, 2),
        errorBorder: _field(t.danger),
        focusedErrorBorder: _field(t.danger, 2),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? t.paper : t.secondary,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? t.ink : t.surfaceHigh,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          shape: pill,
          foregroundColor: WidgetStatePropertyAll(t.ink),
          textStyle: WidgetStatePropertyAll(text.labelLarge),
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: t.paper,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: t.secondary,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: t.paper,
        titleTextStyle: text.headlineSmall,
        contentTextStyle: text.bodyLarge,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Corner.card),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: t.ink,
        contentTextStyle: text.bodyMedium!.copyWith(color: t.paper),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Corner.field),
        ),
      ),
      dividerTheme: DividerThemeData(color: t.divider, space: 1, thickness: 1),
    );
  }

  static OutlineInputBorder _field(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(Corner.field),
        borderSide: BorderSide(color: color, width: width),
      );

  /// Latin names stay in Selawik on Urdu pages; it has no Arabic letters, so
  /// those come from the Naskh.
  static TextTheme _text(BlobTokens t, bool isUrdu) {
    TextStyle style(
      double size,
      FontWeight weight,
      double height, {
      double tracking = 0,
      Color? color,
    }) => TextStyle(
      fontFamily: latin,
      fontFamilyFallback: const [urdu],
      fontSize: size,
      fontWeight: weight,
      // Naskh needs more leading, and tracking would break its joined letters.
      height: isUrdu ? height + .25 : height,
      letterSpacing: isUrdu ? 0 : tracking * size,
      color: color ?? t.ink,
    );

    const light = FontWeight.w300;
    const regular = FontWeight.w400;
    const semibold = FontWeight.w600;
    return TextTheme(
      displayLarge: style(isUrdu ? 68 : 104, light, 1.08, tracking: -.04),
      displayMedium: style(48, light, 1.08, tracking: -.03),
      headlineLarge: style(36, light, 1.12, tracking: -.025),
      headlineMedium: style(28, light, 1.2, tracking: -.015),
      headlineSmall: style(22, light, 1.25, tracking: -.01),
      titleLarge: style(20, semibold, 1.25, tracking: -.01),
      titleMedium: style(16, semibold, 1.3),
      titleSmall: style(14, semibold, 1.3),
      bodyLarge: style(16, regular, 1.5),
      bodyMedium: style(14, regular, 1.45),
      bodySmall: style(13, regular, 1.4, color: t.secondary),
      labelLarge: style(16, semibold, 1.2),
      labelMedium: style(14, semibold, 1.2),
      labelSmall: style(12, semibold, 1.2),
    );
  }
}
