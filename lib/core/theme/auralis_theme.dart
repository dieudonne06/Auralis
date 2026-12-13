import 'package:flutter/material.dart';

/// Identifiants des ambiances visuelles proposées par Auralis.
enum AuralisThemeId { cobalt, solaris, aurora, ivory }

extension AuralisThemeIdX on AuralisThemeId {
  String get storageKey => name;

  String get label => switch (this) {
        AuralisThemeId.cobalt => 'Cobalt',
        AuralisThemeId.solaris => 'Solaris',
        AuralisThemeId.aurora => 'Aurora',
        AuralisThemeId.ivory => 'Ivory',
      };

  String get tagline => switch (this) {
        AuralisThemeId.cobalt => 'Bleu électrique',
        AuralisThemeId.solaris => 'Ambre chaleureux',
        AuralisThemeId.aurora => 'Vert boréal',
        AuralisThemeId.ivory => 'Ivoire signature',
      };

  static AuralisThemeId fromKey(String? key) {
    return AuralisThemeId.values.firstWhere(
      (theme) => theme.name == key,
      orElse: () => AuralisThemeId.cobalt,
    );
  }
}

class _Preset {
  const _Preset({
    required this.accent,
    required this.lightAccent,
    required this.tertiary,
    required this.lightTertiary,
    required this.darkBase,
    required this.lightBase,
  });

  final Color accent;
  final Color lightAccent;
  final Color tertiary;
  final Color lightTertiary;
  final Color darkBase;
  final Color lightBase;
}

const Map<AuralisThemeId, _Preset> _presets = {
  AuralisThemeId.cobalt: _Preset(
    accent: Color(0xFF2563EB),
    lightAccent: Color(0xFF004AC6),
    tertiary: Color(0xFFFFB596),
    lightTertiary: Color(0xFF943700),
    darkBase: Color(0xFF11131B),
    lightBase: Color(0xFFFAF8FF),
  ),
  AuralisThemeId.solaris: _Preset(
    accent: Color(0xFFE86F2C),
    lightAccent: Color(0xFFBC4800),
    tertiary: Color(0xFF7DD3FC),
    lightTertiary: Color(0xFF0E7490),
    darkBase: Color(0xFF15100D),
    lightBase: Color(0xFFFFF8F3),
  ),
  AuralisThemeId.aurora: _Preset(
    accent: Color(0xFF10B981),
    lightAccent: Color(0xFF047857),
    tertiary: Color(0xFFFDE68A),
    lightTertiary: Color(0xFF92400E),
    darkBase: Color(0xFF0A1310),
    lightBase: Color(0xFFF5FBF8),
  ),
  AuralisThemeId.ivory: _Preset(
    accent: Color(0xFFB80035),
    lightAccent: Color(0xFF9F1239),
    tertiary: Color(0xFF8B5CF6),
    lightTertiary: Color(0xFF6D28D9),
    darkBase: Color(0xFF17141A),
    lightBase: Color(0xFFFBF7F2),
  ),
};

Color _mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;
Color _lighten(Color c, double t) => _mix(c, const Color(0xFFFFFFFF), t);
Color _darken(Color c, double t) => _mix(c, const Color(0xFF000000), t);

/// Couleurs additionnelles propres à Auralis.
@immutable
class AuralisTokens extends ThemeExtension<AuralisTokens> {
  const AuralisTokens({
    required this.accent,
    required this.accentSoft,
    required this.hiRes,
    required this.glass,
    required this.glassBorder,
    required this.backdrop,
  });

  final Color accent;
  final Color accentSoft;
  final Color hiRes;
  final Color glass;
  final Color glassBorder;
  final Color backdrop;

  @override
  AuralisTokens copyWith({
    Color? accent,
    Color? accentSoft,
    Color? hiRes,
    Color? glass,
    Color? glassBorder,
    Color? backdrop,
  }) {
    return AuralisTokens(
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      hiRes: hiRes ?? this.hiRes,
      glass: glass ?? this.glass,
      glassBorder: glassBorder ?? this.glassBorder,
      backdrop: backdrop ?? this.backdrop,
    );
  }

  @override
  AuralisTokens lerp(covariant AuralisTokens? other, double t) {
    if (other == null) return this;
    return AuralisTokens(
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      hiRes: Color.lerp(hiRes, other.hiRes, t)!,
      glass: Color.lerp(glass, other.glass, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      backdrop: Color.lerp(backdrop, other.backdrop, t)!,
    );
  }
}

/// Fabrique de thèmes Material 3 alignée sur la maquette Auralis.
class AuralisTheme {
  const AuralisTheme._();

  static Color accentOf(AuralisThemeId id) => _presets[id]!.accent;

  static Color tertiaryOf(AuralisThemeId id) => _presets[id]!.tertiary;

  static ThemeData build(AuralisThemeId id, Brightness brightness) {
    final preset = _presets[id]!;
    final isDark = brightness == Brightness.dark;
    final accent = preset.accent;

    final base = isDark ? preset.darkBase : preset.lightBase;
    final surfaceLowest = isDark
        ? _darken(base, 0.22)
        : _lighten(base, 0.4);
    final surfaceLow = isDark ? _mix(base, Colors.white, 0.025) : _mix(base, Colors.black, 0.018);
    final surface = isDark ? _mix(base, Colors.white, 0.045) : _mix(base, Colors.black, 0.035);
    final surfaceHigh = isDark ? _mix(base, Colors.white, 0.075) : _mix(base, Colors.black, 0.065);
    final surfaceHighest = isDark ? _mix(base, Colors.white, 0.11) : _mix(base, Colors.black, 0.09);

    final primary = isDark ? _lighten(accent, 0.58) : preset.lightAccent;
    final onPrimary = isDark ? _darken(accent, 0.82) : Colors.white;
    final onSurface = isDark ? const Color(0xFFE1E2ED) : const Color(0xFF191B23);
    final onSurfaceVariant = isDark ? const Color(0xFFC3C6D7) : const Color(0xFF434655);
    final outline = isDark ? const Color(0xFF8D90A0) : const Color(0xFF737686);
    final outlineVariant = isDark ? _mix(base, Colors.white, 0.22) : _mix(base, Colors.black, 0.16);
    final tertiary = isDark ? preset.tertiary : preset.lightTertiary;

    final scheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: accent,
      onPrimaryContainer: Colors.white,
      secondary: isDark ? _lighten(accent, 0.4) : _darken(accent, 0.1),
      onSecondary: isDark ? _darken(accent, 0.8) : Colors.white,
      secondaryContainer: _mix(surface, accent, isDark ? 0.2 : 0.14),
      onSecondaryContainer: isDark ? _lighten(accent, 0.72) : _darken(accent, 0.45),
      tertiary: tertiary,
      onTertiary: isDark ? _darken(tertiary, 0.75) : Colors.white,
      tertiaryContainer: _mix(surface, tertiary, 0.28),
      onTertiaryContainer: isDark ? _lighten(tertiary, 0.55) : _darken(tertiary, 0.4),
      error: isDark ? const Color(0xFFFFB4AB) : const Color(0xFFBA1A1A),
      onError: isDark ? const Color(0xFF690005) : Colors.white,
      errorContainer: isDark ? const Color(0xFF93000A) : const Color(0xFFFFDAD6),
      onErrorContainer: isDark ? const Color(0xFFFFDAD6) : const Color(0xFF93000A),
      surface: base,
      onSurface: onSurface,
      surfaceContainerLowest: surfaceLowest,
      surfaceContainerLow: surfaceLow,
      surfaceContainer: surface,
      surfaceContainerHigh: surfaceHigh,
      surfaceContainerHighest: surfaceHighest,
      onSurfaceVariant: onSurfaceVariant,
      outline: outline,
      outlineVariant: outlineVariant,
      inverseSurface: isDark ? const Color(0xFFE1E2ED) : const Color(0xFF2E3039),
      onInverseSurface: isDark ? const Color(0xFF2E3039) : const Color(0xFFF0F0FB),
      inversePrimary: isDark ? _darken(accent, 0.15) : _lighten(accent, 0.42),
      surfaceTint: accent,
    );

    final tokens = AuralisTokens(
      accent: accent,
      accentSoft: accent.withValues(alpha: isDark ? 0.32 : 0.18),
      hiRes: tertiary,
      glass: surface.withValues(alpha: isDark ? 0.72 : 0.78),
      glassBorder: outlineVariant.withValues(alpha: 0.7),
      backdrop: base,
    );

    final textTheme = _textTheme(onSurface, onSurfaceVariant);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: base,
      canvasColor: base,
      fontFamily: 'Geist',
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      extensions: [tokens],
      dividerTheme: DividerThemeData(color: outlineVariant.withValues(alpha: 0.6), thickness: 1),
      sliderTheme: SliderThemeData(
        trackHeight: 4,
        activeTrackColor: accent,
        inactiveTrackColor: surfaceHighest,
        thumbColor: accent,
        overlayColor: accent.withValues(alpha: 0.14),
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
        trackShape: const RoundedRectSliderTrackShape(),
      ),
      iconTheme: IconThemeData(color: onSurface, size: 22),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: Colors.white,
          textStyle: textTheme.labelLarge,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: const StadiumBorder(),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: onSurface,
          side: BorderSide(color: outlineVariant),
          textStyle: textTheme.labelLarge,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: const StadiumBorder(),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: textTheme.bodyMedium?.copyWith(color: onSurfaceVariant.withValues(alpha: 0.7)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide(color: outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide(color: outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide(color: accent, width: 1.4),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: textTheme.headlineMedium,
        contentTextStyle: textTheme.bodyMedium,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceHighest,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: onSurface),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: surfaceHighest,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: outlineVariant),
        ),
        textStyle: textTheme.labelSmall?.copyWith(color: onSurface),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll(outline.withValues(alpha: 0.55)),
        thickness: const WidgetStatePropertyAll(5),
        radius: const Radius.circular(99),
      ),
      tabBarTheme: const TabBarThemeData(dividerColor: Colors.transparent),
    );
  }

  static TextTheme _textTheme(Color onSurface, Color muted) {
    const display = 'SpaceGrotesk';
    const mono = 'SpaceMono';
    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: display,
        fontSize: 40,
        height: 46 / 40,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        color: onSurface,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      displayMedium: TextStyle(
        fontFamily: display,
        fontSize: 32,
        height: 38 / 32,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        color: onSurface,
      ),
      displaySmall: TextStyle(
        fontFamily: display,
        fontSize: 28,
        height: 34 / 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.25,
        color: onSurface,
      ),
      headlineLarge: TextStyle(
        fontFamily: display,
        fontSize: 28,
        height: 34 / 28,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.25,
        color: onSurface,
      ),
      headlineMedium: TextStyle(
        fontFamily: display,
        fontSize: 22,
        height: 28 / 22,
        fontWeight: FontWeight.w600,
        color: onSurface,
      ),
      headlineSmall: TextStyle(
        fontFamily: display,
        fontSize: 20,
        height: 26 / 20,
        fontWeight: FontWeight.w600,
        color: onSurface,
      ),
      titleLarge: TextStyle(
        fontFamily: display,
        fontSize: 18,
        height: 24 / 18,
        fontWeight: FontWeight.w600,
        color: onSurface,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        height: 22 / 16,
        fontWeight: FontWeight.w600,
        color: onSurface,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w600,
        color: onSurface,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w400,
        color: onSurface,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w400,
        color: onSurface,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w400,
        color: muted,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.1,
        color: onSurface,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.2,
        color: onSurface,
      ),
      labelSmall: TextStyle(
        fontFamily: mono,
        fontSize: 11,
        height: 16 / 11,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.2,
        color: muted,
      ),
    );
  }
}

/// Styles monospace utilitaires pour les compteurs et fréquences.
extension AuralisMonoText on TextTheme {
  TextStyle get monoSmall => TextStyle(
        fontFamily: 'SpaceMono',
        fontSize: 11,
        height: 16 / 11,
        letterSpacing: 0.2,
        color: bodySmall?.color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  TextStyle get monoMedium => TextStyle(
        fontFamily: 'SpaceMono',
        fontSize: 13,
        height: 18 / 13,
        color: bodySmall?.color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}
