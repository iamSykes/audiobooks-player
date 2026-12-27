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

enum AccentPreset {
  classic('Classic', null, null),
  amber('Amber', Color(0xFFD97706), Color(0xFFF59E0B)),
  teal('Teal', Color(0xFF0D9488), Color(0xFF2DD4BF)),
  forest('Forest', Color(0xFF15803D), Color(0xFF4ADE80)),
  rose('Rose', Color(0xFFBE123C), Color(0xFFFB7185));

  const AccentPreset(this.label, this.light, this.dark);
  final String label;
  final Color? light;
  final Color? dark;

  static AccentPreset byNameOrClassic(String? name) =>
      AccentPreset.values.firstWhere(
        (p) => p.name == name,
        orElse: () => AccentPreset.classic,
      );
}

enum BackgroundTheme {
  standard('Default'),
  oled('OLED Black'),
  midnight('Midnight'),
  charcoal('Warm Charcoal'),
  sepia('Paper');

  const BackgroundTheme(this.label);
  final String label;

  Color swatch(bool dark) => switch (this) {
    BackgroundTheme.standard =>
      dark ? const Color(0xFF1C1C1E) : const Color(0xFFFFFFFF),
    BackgroundTheme.oled => const Color(0xFF000000),
    BackgroundTheme.midnight => const Color(0xFF0C111C),
    BackgroundTheme.charcoal => const Color(0xFF161412),
    BackgroundTheme.sepia =>
      dark ? const Color(0xFF1E1A16) : const Color(0xFFF6F1E7),
  };

  static BackgroundTheme byNameOrStandard(String? name) =>
      BackgroundTheme.values.firstWhere(
        (b) => b.name == name,
        orElse: () => BackgroundTheme.standard,
      );
}

extension on AppColors {
  AppColors withAccent(Color accent, bool dark) => AppColors(
    canvas: canvas,
    grouped: grouped,
    surface: surface,
    raised: raised,
    sidebar: sidebar,
    fill: fill,
    fillStrong: fillStrong,
    separator: separator,
    controlBorder: controlBorder,
    text: text,
    textSecondary: textSecondary,
    textTertiary: textTertiary,
    accent: accent,
    onAccent: dark ? const Color(0xFF0E1013) : Colors.white,
    accentSoft: accent.withValues(alpha: dark ? 0.22 : 0.14),
    onAccentSoft: accent,
    success: success,
    warning: warning,
    danger: danger,
    onDanger: onDanger,
  );

  AppColors withBackground(BackgroundTheme background, bool dark) {
    if (background == BackgroundTheme.standard) return this;
    if (!dark) {
      if (background != BackgroundTheme.sepia) return this;
      return AppColors(
        canvas: const Color(0xFFF6F1E7),
        grouped: const Color(0xFFEDE5D6),
        surface: const Color(0xFFFBF8F1),
        raised: const Color(0xFFFDFBF6),
        sidebar: const Color(0xFFEFE7D8),
        fill: const Color(0xFFE6DCCB),
        fillStrong: const Color(0xFFD8CCB8),
        separator: const Color(0xFFD9CFBE),
        controlBorder: const Color(0xFF9C8F7A),
        text: const Color(0xFF2B241B),
        textSecondary: const Color(0xFF5F5445),
        textTertiary: const Color(0xFF756856),
        accent: accent,
        onAccent: onAccent,
        accentSoft: accentSoft,
        onAccentSoft: onAccentSoft,
        success: success,
        warning: warning,
        danger: danger,
        onDanger: onDanger,
      );
    }
    return switch (background) {
      BackgroundTheme.standard => this,
      BackgroundTheme.oled => AppColors(
        canvas: const Color(0xFF000000),
        grouped: const Color(0xFF000000),
        surface: const Color(0xFF0E1014),
        raised: const Color(0xFF161920),
        sidebar: const Color(0xFF050608),
        fill: const Color(0xFF14171D),
        fillStrong: const Color(0xFF232731),
        separator: const Color(0x1FFFFFFF),
        controlBorder: const Color(0x3DFFFFFF),
        text: text,
        textSecondary: textSecondary,
        textTertiary: textTertiary,
        accent: accent,
        onAccent: onAccent,
        accentSoft: accentSoft,
        onAccentSoft: onAccentSoft,
        success: success,
        warning: warning,
        danger: danger,
        onDanger: onDanger,
      ),
      BackgroundTheme.midnight => AppColors(
        canvas: const Color(0xFF0C111C),
        grouped: const Color(0xFF090D16),
        surface: const Color(0xFF131A29),
        raised: const Color(0xFF1A2336),
        sidebar: const Color(0xFF090D16),
        fill: const Color(0xFF151C2B),
        fillStrong: const Color(0xFF222D42),
        separator: const Color(0xFF202A3E),
        controlBorder: const Color(0xFF475775),
        text: const Color(0xFFF1F5FB),
        textSecondary: const Color(0xFFA7B3C7),
        textTertiary: const Color(0xFF8391A9),
        accent: accent,
        onAccent: onAccent,
        accentSoft: accentSoft,
        onAccentSoft: onAccentSoft,
        success: success,
        warning: warning,
        danger: danger,
        onDanger: onDanger,
      ),
      BackgroundTheme.charcoal || BackgroundTheme.sepia => AppColors(
        canvas: const Color(0xFF161412),
        grouped: const Color(0xFF12100E),
        surface: const Color(0xFF1E1B18),
        raised: const Color(0xFF26221F),
        sidebar: const Color(0xFF110F0E),
        fill: const Color(0xFF211E1B),
        fillStrong: const Color(0xFF312C28),
        separator: const Color(0xFF2D2824),
        controlBorder: const Color(0xFF6B6158),
        text: const Color(0xFFF4F0EB),
        textSecondary: const Color(0xFFB7AEA4),
        textTertiary: const Color(0xFF978D83),
        accent: accent,
        onAccent: onAccent,
        accentSoft: accentSoft,
        onAccentSoft: onAccentSoft,
        success: success,
        warning: warning,
        danger: danger,
        onDanger: onDanger,
      ),
    };
  }
}

ThemeData buildTheme(
  Brightness brightness, {
  TargetPlatform? platform,
  AccentPreset accent = AccentPreset.classic,
  BackgroundTheme background = BackgroundTheme.standard,
}) {
  final desktop = (platform ?? defaultTargetPlatform) != TargetPlatform.android;
  final dark = brightness == Brightness.dark;
  // Phones use true black in dark mode; desktop uses dark grey.
  final base = !dark
      ? _lightColors
      : desktop
      ? _darkColors
      : _oledColors;
  final themed = base.withBackground(background, dark);
  final override = dark ? accent.dark : accent.light;
  final c = override == null ? themed : themed.withAccent(override, dark);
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
