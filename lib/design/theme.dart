import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

part 'tokens.g.dart';

class AppColors {
  const AppColors({
    required this.canvas,
    required this.grouped,
    required this.surface,
    required this.raised,
    required this.sidebar,
    required this.fill,
    required this.fillStrong,
    required this.separator,
    required this.controlBorder,
    required this.text,
    required this.textSecondary,
    required this.textTertiary,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.onAccentSoft,
    required this.success,
    required this.warning,
    required this.danger,
    required this.onDanger,
  });

  final Color canvas, grouped, surface, raised, sidebar;
  final Color fill, fillStrong, separator, controlBorder;
  final Color text, textSecondary, textTertiary;
  final Color accent, onAccent, accentSoft, onAccentSoft;
  final Color success, warning, danger, onDanger;
}

class AppType {
  const AppType({
    required this.display,
    required this.title1,
    required this.title2,
    required this.headline,
    required this.body,
    required this.callout,
    required this.subhead,
    required this.caption,
  });

  final TextStyle display, title1, title2, headline;
  final TextStyle body, callout, subhead, caption;
}

class AppTheme extends ThemeExtension<AppTheme> {
  const AppTheme({
    required this.colors,
    required this.typography,
    required this.isDesktop,
  });

  final AppColors colors;
  final AppType typography;
  final bool isDesktop;

  @override
  AppTheme copyWith() => this;

  @override
  AppTheme lerp(AppTheme? other, double t) => t < 0.5 ? this : other ?? this;
}

extension AppThemeContext on BuildContext {
  AppTheme get _app => Theme.of(this).extension<AppTheme>()!;
  AppColors get colors => _app.colors;
  AppType get type => _app.typography;
  bool get isDesktop => _app.isDesktop;
}

ThemeData buildTheme(Brightness brightness, {TargetPlatform? platform}) {
  final desktop = (platform ?? defaultTargetPlatform) != TargetPlatform.android;
  final dark = brightness == Brightness.dark;
  // Phones use true black in dark mode; desktop uses dark grey.
  final c = !dark
      ? _lightColors
      : desktop
      ? _darkColors
      : _oledColors;
  final type = desktop ? _desktopType : _mobileType;
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(Corner.control),
    borderSide: BorderSide(color: c.controlBorder),
  );
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(Corner.control),
  );
  final buttonSize = Size(64, desktop ? 36 : 48);
  return ThemeData(
    brightness: brightness,
    // Sizes come from the design; do not shrink them again on desktop.
    visualDensity: VisualDensity.standard,
    fontFamily: 'Inter',
    splashFactory: NoSplash.splashFactory,
    scaffoldBackgroundColor: c.canvas,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: c.accent,
      onPrimary: c.onAccent,
      secondary: c.accent,
      onSecondary: c.onAccent,
      secondaryContainer: c.accentSoft,
      onSecondaryContainer: c.onAccentSoft,
      error: c.danger,
      onError: c.onDanger,
      surface: c.canvas,
      onSurface: c.text,
      onSurfaceVariant: c.textSecondary,
      surfaceContainer: c.raised,
      surfaceContainerHigh: c.raised,
      outline: c.controlBorder,
      outlineVariant: c.separator,
    ),
    textTheme: TextTheme(
      bodyLarge: type.body,
      bodyMedium: type.callout,
      bodySmall: type.caption,
      titleLarge: type.title2,
      titleMedium: type.headline,
      labelLarge: type.headline,
    ).apply(bodyColor: c.text, displayColor: c.text),
    inputDecorationTheme: InputDecorationThemeData(
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: BorderSide(color: c.accent, width: 2),
      ),
      errorMaxLines: 3,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: buttonSize,
        shape: buttonShape,
        textStyle: type.headline,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: buttonSize,
        shape: buttonShape,
        textStyle: type.headline,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.raised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Corner.sheet),
      ),
    ),
    extensions: [AppTheme(colors: c, typography: type, isDesktop: desktop)],
  );
}
