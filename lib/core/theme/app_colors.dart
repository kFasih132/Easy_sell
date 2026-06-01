import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Modern Gradients
  static const Gradient primaryGradient = LinearGradient(
    colors: [Color(0xFF4F46E5), Color(0xFF6366F1)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const Gradient accentGradient = LinearGradient(
    colors: [Color(0xFF8B5CF6), Color(0xFFA78BFA)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const Gradient skyGradient = LinearGradient(
    colors: [Color(0xFF0EA5E9), Color(0xFF38BDF8)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const Gradient darkGradient = LinearGradient(
    colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const Gradient surfaceGradient = LinearGradient(
    colors: [Color(0xFFFFFFFF), Color(0xFFF8FAFC)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // Modern Indigo/Slate Color Scheme
  static const Color primary = Color(0xFF4F46E5); // Indigo 600
  static const Color primaryDark = Color(0xFF3730A3); // Indigo 800
  static const Color primaryLight = Color(0xFF818CF8); // Indigo 400
  static const Color primaryContainer = Color(0xFFE0E7FF); // Indigo 100
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onPrimaryContainer = Color(0xFF312E81); // Indigo 900

  static const Color secondary = Color(0xFF0EA5E9); // Sky 500
  static const Color secondaryDark = Color(0xFF0369A1); // Sky 700
  static const Color secondaryLight = Color(0xFF38BDF8); // Sky 400
  static const Color secondaryContainer = Color(0xFFE0F2FE); // Sky 100
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color onSecondaryContainer = Color(0xFF0C4A6E); // Sky 900

  static const Color tertiary = Color(0xFFF59E0B); // Amber 500
  static const Color tertiaryDark = Color(0xFFB45309); // Amber 700
  static const Color tertiaryLight = Color(0xFFFBBF24); // Amber 400
  static const Color tertiaryContainer = Color(0xFFFEF3C7); // Amber 100
  static const Color onTertiary = Color(0xFFFFFFFF);
  static const Color onTertiaryContainer = Color(0xFF78350F); // Amber 900

  static const Color error = Color(0xFFEF4444); // Red 500
  static const Color errorDark = Color(0xFFB91C1C); // Red 700
  static const Color errorLight = Color(0xFFF87171); // Red 400
  static const Color errorContainer = Color(0xFFFEE2E2); // Red 100
  static const Color onError = Color(0xFFFFFFFF);
  static const Color onErrorContainer = Color(0xFF7F1D1D); // Red 900

  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceDark = Color(0xFF1E293B); // Slate 800
  static const Color surfaceContainer = Color(0xFFF8FAFC); // Slate 50
  static const Color surfaceContainerHigh = Color(0xFFF1F5F9); // Slate 100
  static const Color onSurface = Color(0xFF0F172A); // Slate 900
  static const Color onSurfaceVariant = Color(0xFF475569); // Slate 600
  static const Color onSurfaceVariantLight = Color(0xFF94A3B8); // Slate 400

  static const Color background = Color(0xFFF8FAFC); // Slate 50
  static const Color backgroundDark = Color(0xFF0F172A); // Slate 900
  static const Color onBackground = Color(0xFF0F172A); // Slate 900
  static const Color onBackgroundVariant = Color(0xFF334155); // Slate 700

  static const Color outline = Color(0xFFE2E8F0); // Slate 200
  static const Color outlineVariant = Color(0xFFF1F5F9); // Slate 100
  static const Color outlineLight = Color(0xFFF8FAFC); // Slate 50

  static const Color accent = Color(0xFF8B5CF6); // Violet 500
  static const Color accentDark = Color(0xFF6D28D9); // Violet 700
  static const Color accentLight = Color(0xFFA78BFA); // Violet 400
  static const Color accentContainer = Color(0xFFEDE9FE); // Violet 100
  static const Color onAccent = Color(0xFFFFFFFF);
  static const Color onAccentContainer = Color(0xFF4C1D95); // Violet 900

  static const Color success = Color(0xFF10B981); // Emerald 500
  static const Color successContainer = Color(0xFFD1FAE5); // Emerald 100
  static const Color onSuccess = Color(0xFFFFFFFF);
  static const Color onSuccessContainer = Color(0xFF064E3B); // Emerald 900

  static const Color warning = Color(0xFFF59E0B);
  static const Color warningContainer = Color(0xFFFEF3C7);
  static const Color onWarning = Color(0xFFFFFFFF);
  static const Color onWarningContainer = Color(0xFF92400E);

  static const Color info = Color(0xFF0EA5E9);
  static const Color infoContainer = Color(0xFFE0F2FE);
  static const Color onInfo = Color(0xFFFFFFFF);
  static const Color onInfoContainer = Color(0xFF0C4A6E);

  static const Color shadow = Color(0x0F000000); // 6% black
  static const Color shadowLight = Color(0x08000000); // 3% black
  static const Color shadowDark = Color(0x1A000000); // 10% black

  static const Color overlay = Color(0x660F172A); // 40% slate-900
  static const Color overlayLight = Color(0x330F172A); // 20% slate-900
  static const Color overlayDark = Color(0xB30F172A); // 70% slate-900

  static const Color transparent = Color(0x00000000);

  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);

  static const Color textPrimary = Color(0xFF0F172A); // Slate 900
  static const Color textSecondary = Color(0xFF475569); // Slate 600
  static const Color textHint = Color(0xFF94A3B8); // Slate 400

  static ColorScheme get lightColorScheme => const ColorScheme.light(
    primary: primary,
    onPrimary: onPrimary,
    primaryContainer: primaryContainer,
    onPrimaryContainer: onPrimaryContainer,
    secondary: secondary,
    onSecondary: onSecondary,
    secondaryContainer: secondaryContainer,
    onSecondaryContainer: onSecondaryContainer,
    tertiary: tertiary,
    onTertiary: onTertiary,
    tertiaryContainer: tertiaryContainer,
    onTertiaryContainer: onTertiaryContainer,
    error: error,
    onError: onError,
    errorContainer: errorContainer,
    onErrorContainer: onErrorContainer,
    surface: surface,
    onSurface: onSurface,
    surfaceContainer: surfaceContainer,
    outline: outline,
    outlineVariant: outlineVariant,
    shadow: shadow,
    scrim: overlay,
  );

  static ColorScheme get darkColorScheme => const ColorScheme.dark(
    primary: primaryLight,
    onPrimary: onPrimary,
    primaryContainer: primaryContainer,
    onPrimaryContainer: onPrimaryContainer,
    secondary: secondaryLight,
    onSecondary: onSecondary,
    secondaryContainer: secondaryContainer,
    onSecondaryContainer: onSecondaryContainer,
    tertiary: tertiaryLight,
    onTertiary: onTertiary,
    tertiaryContainer: tertiaryContainer,
    onTertiaryContainer: onTertiaryContainer,
    error: errorLight,
    onError: onError,
    errorContainer: errorContainer,
    onErrorContainer: onErrorContainer,
    surface: surfaceDark,
    onSurface: white,
    surfaceContainer: backgroundDark,
    outline: gray700,
    outlineVariant: gray800,
    shadow: shadowDark,
    scrim: overlayDark,
  );

  // Modern Slate Gray Scale
  static const Color gray50 = Color(0xFFF8FAFC);
  static const Color gray100 = Color(0xFFF1F5F9);
  static const Color gray200 = Color(0xFFE2E8F0);
  static const Color gray300 = Color(0xFFCBD5E1);
  static const Color gray400 = Color(0xFF94A3B8);
  static const Color gray500 = Color(0xFF64748B);
  static const Color gray600 = Color(0xFF475569);
  static const Color gray700 = Color(0xFF334155);
  static const Color gray800 = Color(0xFF1E293B);
  static const Color gray900 = Color(0xFF0F172A);
}
