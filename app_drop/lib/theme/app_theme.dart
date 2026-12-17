import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTokens {
  // Border Radii
  static const double radiusSm = 8;
  static const double radiusDefault = 10;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 20;
  static const double radiusFull = 9999;

  // Spacing Gutters
  static const double gutterXs = 4;
  static const double gutterSm = 8;
  static const double gutterMd = 12;
  static const double gutterLg = 16;
  static const double gutterXl = 20;
  static const double section = 24;
  static const double pageMargin = 16;

  // Transition Durations
  static const Duration stateChange = Duration(milliseconds: 100);
  static const Duration surfaceEnter = Duration(milliseconds: 220);
  static const Duration surfaceExit = Duration(milliseconds: 150);
}

@immutable
class AppVaultSemanticColors extends ThemeExtension<AppVaultSemanticColors> {
  const AppVaultSemanticColors({
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.onWarningContainer,
  });

  final Color success;
  final Color onSuccess;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color warning;
  final Color onWarning;
  final Color warningContainer;
  final Color onWarningContainer;

  static const light = AppVaultSemanticColors(
    success: Color(0xFF006D30),
    onSuccess: Color(0xFFFFFFFF),
    successContainer: Color(0xFF95F8A7),
    onSuccessContainer: Color(0xFF00210A),
    warning: Color(0xFF904D00),
    onWarning: Color(0xFFFFFFFF),
    warningContainer: Color(0xFFFFDCC3),
    onWarningContainer: Color(0xFF2F1500),
  );

  static const dark = AppVaultSemanticColors(
    success: Color(0xFF79DB8D),
    onSuccess: Color(0xFF003916),
    successContainer: Color(0xFF005323),
    onSuccessContainer: Color(0xFF95F8A7),
    warning: Color(0xFFFFB77D),
    onWarning: Color(0xFF4D2600),
    warningContainer: Color(0xFF6E3900),
    onWarningContainer: Color(0xFFFFDCC3),
  );

  @override
  AppVaultSemanticColors copyWith({
    Color? success,
    Color? onSuccess,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? onWarningContainer,
  }) {
    return AppVaultSemanticColors(
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
    );
  }

  @override
  AppVaultSemanticColors lerp(
    covariant ThemeExtension<AppVaultSemanticColors>? other,
    double t,
  ) {
    if (other is! AppVaultSemanticColors) return this;
    return AppVaultSemanticColors(
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      successContainer: Color.lerp(successContainer, other.successContainer, t)!,
      onSuccessContainer: Color.lerp(onSuccessContainer, other.onSuccessContainer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      warningContainer: Color.lerp(warningContainer, other.warningContainer, t)!,
      onWarningContainer: Color.lerp(onWarningContainer, other.onWarningContainer, t)!,
    );
  }
}

class AppTextStyles {
  static TextStyle headlineLg(Color color) => GoogleFonts.sora(
        fontSize: 24,
        height: 30 / 24,
        letterSpacing: -0.3,
        fontWeight: FontWeight.w600,
        color: color,
      );

  static TextStyle headlineMd(Color color, {bool tabular = false}) =>
      GoogleFonts.sora(
        fontSize: 20,
        height: 26 / 20,
        letterSpacing: -0.2,
        fontWeight: FontWeight.w600,
        color: color,
        fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
      );

  static TextStyle titleMd(Color color) => GoogleFonts.sora(
        fontSize: 16,
        height: 22 / 16,
        letterSpacing: -0.1,
        fontWeight: FontWeight.w600,
        color: color,
      );

  static TextStyle bodyLg(Color color) => GoogleFonts.inter(
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w400,
        color: color,
      );

  static TextStyle bodyMd(Color color) => GoogleFonts.inter(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w400,
        color: color,
      );

  static TextStyle bodySm(Color color, {bool tabular = false}) =>
      GoogleFonts.inter(
        fontSize: 12,
        height: 16 / 12,
        letterSpacing: 0.1,
        fontWeight: FontWeight.w400,
        color: color,
        fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
      );

  static TextStyle labelLg(Color color) => GoogleFonts.inter(
        fontSize: 14,
        height: 20 / 14,
        letterSpacing: 0.1,
        fontWeight: FontWeight.w600,
        color: color,
      );

  static TextStyle labelMd(Color color, {bool tabular = false}) =>
      GoogleFonts.inter(
        fontSize: 12,
        height: 16 / 12,
        letterSpacing: 0.2,
        fontWeight: FontWeight.w600,
        color: color,
        fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
      );

  static TextStyle labelSm(Color color) => GoogleFonts.inter(
        fontSize: 11,
        height: 14 / 11,
        letterSpacing: 0.25,
        fontWeight: FontWeight.w500,
        color: color,
      );

  static TextStyle monoMd(Color color) => GoogleFonts.jetBrainsMono(
        fontSize: 13,
        height: 18 / 13,
        fontWeight: FontWeight.w500,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle monoSm(Color color) => GoogleFonts.jetBrainsMono(
        fontSize: 11,
        height: 16 / 11,
        fontWeight: FontWeight.w500,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}

class AppVaultTheme {
  static const ColorScheme lightColorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF00452A),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFF1B5E3F),
    onPrimaryContainer: Color(0xFF93D5AE),
    secondary: Color(0xFF904D00),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFFE932C),
    onSecondaryContainer: Color(0xFF663500),
    tertiary: Color(0xFF65292D),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFF813F43),
    onTertiaryContainer: Color(0xFFFFB3B6),
    error: Color(0xFFBA1A1A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF93000A),
    surface: Color(0xFFF5FBF2),
    onSurface: Color(0xFF171D18),
    surfaceDim: Color(0xFFD5DCD3),
    surfaceBright: Color(0xFFF5FBF2),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFEFF5ED),
    surfaceContainer: Color(0xFFE9F0E7),
    surfaceContainerHigh: Color(0xFFE3EAE1),
    surfaceContainerHighest: Color(0xFFDEE4DC),
    onSurfaceVariant: Color(0xFF404942),
    outline: Color(0xFF707972),
    outlineVariant: Color(0xFFBFC9C0),
    inverseSurface: Color(0xFF2B322C),
    onInverseSurface: Color(0xFFECF3EA),
    inversePrimary: Color(0xFF93D5AE),
  );

  static const ColorScheme darkColorScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF93D5AE),
    onPrimary: Color(0xFF003822),
    primaryContainer: Color(0xFF1B5E3F),
    onPrimaryContainer: Color(0xFF93D5AE),
    secondary: Color(0xFFFFB77D),
    onSecondary: Color(0xFF4D2600),
    secondaryContainer: Color(0xFFD97707),
    onSecondaryContainer: Color(0xFF3C1C00),
    tertiary: Color(0xFFFFB3B5),
    onTertiary: Color(0xFF561D22),
    tertiaryContainer: Color(0xFF813F43),
    onTertiaryContainer: Color(0xFFFFB3B6),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: Color(0xFF0E1510),
    onSurface: Color(0xFFDEE4DC),
    surfaceDim: Color(0xFF0E1510),
    surfaceBright: Color(0xFF343B35),
    surfaceContainerLowest: Color(0xFF09100B),
    surfaceContainerLow: Color(0xFF171D18),
    surfaceContainer: Color(0xFF1B211C),
    surfaceContainerHigh: Color(0xFF252C26),
    surfaceContainerHighest: Color(0xFF303631),
    onSurfaceVariant: Color(0xFFBFC9C0),
    outline: Color(0xFF8A938B),
    outlineVariant: Color(0xFF404942),
    inverseSurface: Color(0xFFDEE4DC),
    onInverseSurface: Color(0xFF2B322C),
    inversePrimary: Color(0xFF296A4A),
  );

  static ThemeData build(ColorScheme scheme, AppVaultSemanticColors semantic) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      extensions: [semantic],
      textTheme: GoogleFonts.interTextTheme().apply(
        bodyColor: scheme.onSurface,
        displayColor: scheme.onSurface,
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLowest,
        hintStyle: AppTextStyles.bodyMd(scheme.onSurfaceVariant),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppTokens.gutterMd,
          vertical: AppTokens.gutterSm + 2,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusDefault),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusDefault),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
    );
  }

  static ThemeData get light =>
      build(lightColorScheme, AppVaultSemanticColors.light);

  static ThemeData get dark =>
      build(darkColorScheme, AppVaultSemanticColors.dark);
}

extension AppVaultThemeContext on BuildContext {
  ColorScheme get cs => Theme.of(this).colorScheme;
  AppVaultSemanticColors get sem =>
      Theme.of(this).extension<AppVaultSemanticColors>()!;
}
