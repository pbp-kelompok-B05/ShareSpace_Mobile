import 'package:flutter/material.dart';

/// Tema aplikasi yang mengikuti design system Figma ShareSpace
/// (FinalTermDesign): latar krem, kartu putih bergaris tipis, AppBar putih,
/// tombol hijau/lime, chip dan FAB berbentuk pill.
/// Font memakai bawaan platform; font web (DM Sans/Manrope) belum dipasang.
class AppTheme {
  const AppTheme._();

  static ThemeData get light => _build(
    brightness: Brightness.light,
    primary: const Color(0xFF216C4C),
    onPrimary: Colors.white,
    surface: Colors.white,
    background: const Color(0xFFF3F4EE),
    subtle: const Color(0xFFF6F7F2),
    ink: const Color(0xFF1C3029),
    muted: const Color(0xFF607168),
    line: const Color(0xFFE1E7DB),
    error: const Color(0xFFB91C1C),
    errorContainer: const Color(0xFFFEF2F2),
    accent: const Color(0xFFD9EEA9),
    onAccent: const Color(0xFF1E4D38),
  );

  static ThemeData get dark => _build(
    brightness: Brightness.dark,
    primary: const Color(0xFF9AD9A8),
    onPrimary: const Color(0xFF0E1A14),
    surface: const Color(0xFF16261E),
    background: const Color(0xFF0E1A14),
    subtle: const Color(0xFF1B2E24),
    ink: const Color(0xFFF3F4EE),
    muted: const Color(0xFFA3B5AA),
    line: const Color(0xFF263D32),
    error: const Color(0xFFF3A6A6),
    errorContainer: const Color(0xFF3A1A1A),
    accent: const Color(0xFF263D32),
    onAccent: const Color(0xFFD9EEA9),
  );

  static ThemeData _build({
    required Brightness brightness,
    required Color primary,
    required Color onPrimary,
    required Color surface,
    required Color background,
    required Color subtle,
    required Color ink,
    required Color muted,
    required Color line,
    required Color error,
    required Color errorContainer,
    required Color accent,
    required Color onAccent,
  }) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      secondary: accent,
      onSecondary: onAccent,
      secondaryContainer: accent,
      onSecondaryContainer: onAccent,
      error: error,
      onError: onPrimary,
      errorContainer: errorContainer,
      onErrorContainer: error,
      surface: surface,
      onSurface: ink,
      onSurfaceVariant: muted,
      surfaceContainerHighest: subtle,
      outline: line,
      outlineVariant: line,
    );
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    const buttonText = TextStyle(fontWeight: FontWeight.w700, fontSize: 14);
    OutlineInputBorder inputBorder(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: width),
        );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
    );
    final text = base.textTheme.apply(bodyColor: ink, displayColor: ink);

    return base.copyWith(
      scaffoldBackgroundColor: background,
      textTheme: text.copyWith(
        headlineSmall: text.headlineSmall?.copyWith(
          fontWeight: FontWeight.w800,
        ),
        titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        titleSmall: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: ink,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        shape: Border(bottom: BorderSide(color: line)),
      ),
      drawerTheme: DrawerThemeData(backgroundColor: surface),
      listTileTheme: ListTileThemeData(
        selectedColor: primary,
        iconColor: muted,
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: line),
        ),
      ),
      dividerTheme: DividerThemeData(color: line, thickness: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        hintStyle: TextStyle(color: muted),
        border: inputBorder(line),
        enabledBorder: inputBorder(line),
        disabledBorder: inputBorder(line),
        focusedBorder: inputBorder(primary, 1.5),
        errorBorder: inputBorder(error),
        focusedErrorBorder: inputBorder(error, 1.5),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          elevation: 0,
          minimumSize: const Size(48, 48),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: surface,
          foregroundColor: ink,
          minimumSize: const Size(48, 48),
          side: BorderSide(color: line),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          textStyle: buttonText,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: onPrimary,
        shape: const StadiumBorder(),
        extendedTextStyle: buttonText,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: primary,
        secondarySelectedColor: primary,
        side: BorderSide(color: line),
        shape: const StadiumBorder(),
        showCheckmark: false,
        labelStyle: TextStyle(color: ink, fontWeight: FontWeight.w600),
        secondaryLabelStyle: TextStyle(
          color: onPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: surface,
          selectedBackgroundColor: primary,
          selectedForegroundColor: onPrimary,
          foregroundColor: muted,
          side: BorderSide(color: line),
          textStyle: buttonText,
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: primary,
        unselectedLabelColor: muted,
        indicatorColor: primary,
        dividerColor: line,
        labelStyle: buttonText,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1E4D38),
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: primary),
      popupMenuTheme: PopupMenuThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: line),
        ),
      ),
    );
  }
}
