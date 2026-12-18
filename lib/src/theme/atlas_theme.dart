import 'package:flutter/material.dart';

enum AtlasAccent { coral, ocean, forest, violet }

@immutable
class AtlasPalette extends ThemeExtension<AtlasPalette> {
  const AtlasPalette({
    required this.background,
    required this.surface,
    required this.surfaceLow,
    required this.surfaceHigh,
    required this.surfaceHighest,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.text,
    required this.muted,
    required this.outline,
    required this.success,
    required this.warning,
    required this.sky,
    required this.violet,
  });

  final Color background;
  final Color surface;
  final Color surfaceLow;
  final Color surfaceHigh;
  final Color surfaceHighest;
  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color text;
  final Color muted;
  final Color outline;
  final Color success;
  final Color warning;
  final Color sky;
  final Color violet;

  static AtlasPalette dark(AtlasAccent accent) {
    final colors = _accentColors(accent, true);
    return AtlasPalette(
      background: const Color(0xFF0A0A0A),
      surface: const Color(0xFF121212),
      surfaceLow: const Color(0xFF0F0F0F),
      surfaceHigh: const Color(0xFF242424),
      surfaceHighest: const Color(0xFF303030),
      primary: colors.primary,
      onPrimary: colors.onPrimary,
      primaryContainer: colors.container,
      onPrimaryContainer: colors.onContainer,
      text: const Color(0xFFF8FAFC),
      muted: const Color(0xFFB3B3B3),
      outline: const Color(0xFF31302F),
      success: const Color(0xFF34D399),
      warning: const Color(0xFFF8B477),
      sky: const Color(0xFF7DD3FC),
      violet: const Color(0xFFC2A0FF),
    );
  }

  static AtlasPalette light(AtlasAccent accent) {
    final colors = _accentColors(accent, false);
    return AtlasPalette(
      background: const Color(0xFFF5F5F5),
      surface: const Color(0xFFFFFFFF),
      surfaceLow: const Color(0xFFFAFAFA),
      surfaceHigh: const Color(0xFFE8E8E8),
      surfaceHighest: const Color(0xFFD6D6D6),
      primary: colors.primary,
      onPrimary: colors.onPrimary,
      primaryContainer: colors.container,
      onPrimaryContainer: colors.onContainer,
      text: const Color(0xFF171717),
      muted: const Color(0xFF686868),
      outline: const Color(0xFFD4D4D4),
      success: const Color(0xFF147A4B),
      warning: const Color(0xFFA15D00),
      sky: const Color(0xFF1D6B96),
      violet: const Color(0xFF7043B5),
    );
  }

  static _AccentColors _accentColors(AtlasAccent accent, bool dark) {
    switch (accent) {
      case AtlasAccent.ocean:
        return _AccentColors(
          primary: dark ? const Color(0xFF73B7FF) : const Color(0xFF1769AA),
          onPrimary: dark ? const Color(0xFF071A2F) : const Color(0xFFFFFFFF),
          container: dark ? const Color(0xFF133457) : const Color(0xFFD8ECFF),
          onContainer: dark ? const Color(0xFFD3E8FF) : const Color(0xFF0B3559),
        );
      case AtlasAccent.forest:
        return _AccentColors(
          primary: dark ? const Color(0xFF72D6A0) : const Color(0xFF18764A),
          onPrimary: dark ? const Color(0xFF072215) : const Color(0xFFFFFFFF),
          container: dark ? const Color(0xFF123D28) : const Color(0xFFD4F5E4),
          onContainer: dark ? const Color(0xFFD0F6E1) : const Color(0xFF0A3E25),
        );
      case AtlasAccent.violet:
        return _AccentColors(
          primary: dark ? const Color(0xFFC2A0FF) : const Color(0xFF7043B5),
          onPrimary: dark ? const Color(0xFF1D0B38) : const Color(0xFFFFFFFF),
          container: dark ? const Color(0xFF35205C) : const Color(0xFFEDE2FF),
          onContainer: dark ? const Color(0xFFEDE2FF) : const Color(0xFF35205C),
        );
      case AtlasAccent.coral:
        return _AccentColors(
          primary: dark ? const Color(0xFFF59879) : const Color(0xFFB84D32),
          onPrimary: dark ? const Color(0xFF17120F) : const Color(0xFFFFFFFF),
          container: dark ? const Color(0xFF4A251B) : const Color(0xFFFDE4DC),
          onContainer: dark ? const Color(0xFFFFD8CB) : const Color(0xFF5C2012),
        );
    }
  }

  @override
  AtlasPalette copyWith({
    Color? background,
    Color? surface,
    Color? surfaceLow,
    Color? surfaceHigh,
    Color? surfaceHighest,
    Color? primary,
    Color? onPrimary,
    Color? primaryContainer,
    Color? onPrimaryContainer,
    Color? text,
    Color? muted,
    Color? outline,
    Color? success,
    Color? warning,
    Color? sky,
    Color? violet,
  }) {
    return AtlasPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceLow: surfaceLow ?? this.surfaceLow,
      surfaceHigh: surfaceHigh ?? this.surfaceHigh,
      surfaceHighest: surfaceHighest ?? this.surfaceHighest,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryContainer: primaryContainer ?? this.primaryContainer,
      onPrimaryContainer: onPrimaryContainer ?? this.onPrimaryContainer,
      text: text ?? this.text,
      muted: muted ?? this.muted,
      outline: outline ?? this.outline,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      sky: sky ?? this.sky,
      violet: violet ?? this.violet,
    );
  }

  @override
  AtlasPalette lerp(AtlasPalette? other, double t) {
    if (other == null) return this;
    return AtlasPalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceLow: Color.lerp(surfaceLow, other.surfaceLow, t)!,
      surfaceHigh: Color.lerp(surfaceHigh, other.surfaceHigh, t)!,
      surfaceHighest: Color.lerp(surfaceHighest, other.surfaceHighest, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      primaryContainer: Color.lerp(
        primaryContainer,
        other.primaryContainer,
        t,
      )!,
      onPrimaryContainer: Color.lerp(
        onPrimaryContainer,
        other.onPrimaryContainer,
        t,
      )!,
      text: Color.lerp(text, other.text, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      sky: Color.lerp(sky, other.sky, t)!,
      violet: Color.lerp(violet, other.violet, t)!,
    );
  }
}

@immutable
class _AccentColors {
  const _AccentColors({
    required this.primary,
    required this.onPrimary,
    required this.container,
    required this.onContainer,
  });

  final Color primary;
  final Color onPrimary;
  final Color container;
  final Color onContainer;
}

ThemeData _theme(AtlasPalette palette, Brightness brightness) {
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: 'Inter',
  );
  final scheme = base.colorScheme.copyWith(
    primary: palette.primary,
    onPrimary: palette.onPrimary,
    primaryContainer: palette.primaryContainer,
    onPrimaryContainer: palette.onPrimaryContainer,
    secondary: palette.sky,
    onSecondary: brightness == Brightness.dark
        ? const Color(0xFF082334)
        : Colors.white,
    surface: palette.surface,
    onSurface: palette.text,
    error: const Color(0xFFEF6B6B),
    onError: const Color(0xFF3D0A0A),
  );
  return base.copyWith(
    colorScheme: scheme,
    scaffoldBackgroundColor: palette.background,
    canvasColor: palette.surface,
    dividerColor: palette.outline,
    extensions: <ThemeExtension<dynamic>>[palette],
    textTheme: base.textTheme.apply(
      fontFamily: 'Inter',
      bodyColor: palette.text,
      displayColor: palette.text,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.surfaceHigh,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: palette.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: palette.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: palette.primary),
      ),
      hintStyle: TextStyle(color: palette.muted),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: palette.surface,
      modalBackgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: palette.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    iconTheme: IconThemeData(color: palette.muted),
    popupMenuTheme: PopupMenuThemeData(color: palette.surfaceHigh),
  );
}

class AtlasTheme {
  static ThemeData dark(AtlasAccent accent) =>
      _theme(AtlasPalette.dark(accent), Brightness.dark);
  static ThemeData light(AtlasAccent accent) =>
      _theme(AtlasPalette.light(accent), Brightness.light);
}

extension AtlasContext on BuildContext {
  AtlasPalette get atlas => Theme.of(this).extension<AtlasPalette>()!;
}
