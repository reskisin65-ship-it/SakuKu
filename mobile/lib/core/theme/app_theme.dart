import 'package:flutter/material.dart';

abstract final class AppPalette {
  static const primary = Color(0xFF237463);
  static const primaryDark = Color(0xFF176B50);
  static const ink = Color(0xFF1C1C15);
  static const muted = Color(0xFF48473E);
  static const canvas = Color(0xFFFDF9ED);
  static const lavender = Color(0xFF9085E8);
  static const lavenderSoft = Color(0xFFF7F3E7);
  static const pink = Color(0xFFFFD9DD);
  static const pinkBlock = Color(0xFFF25C84);
  static const peach = Color(0xFFFFE6BF);
  static const peachInk = Color(0xFF5C3500);
  static const orangeBlock = Color(0xFFF5A623);
  static const mint = Color(0xFFC8F5E3);
  static const mintInk = Color(0xFF0B4633);
  static const tealBlock = Color(0xFF237463);
  static const blue = Color(0xFF9DF3DC);
  static const blueInk = Color(0xFF006B59);
  static const rose = Color(0xFFFFD9DD);
  static const roseInk = Color(0xFFBA1A1A);
  static const darkInk = Color(0xFF1C1E24);
  static const purpleDeep = Color(0xFF5A4FCF);
  static const surface = Colors.white;
  static const border = Color(0xFFCAC6BB);
  static const surfaceHigh = Color(0xFFECE8DC);
}

abstract final class AppRadius {
  static const small = 14.0;
  static const medium = 20.0;
  static const large = 28.0;
  static const extraLarge = 32.0;
}

class AppTheme {
  AppTheme._();

  static const backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppPalette.pink, AppPalette.peach, AppPalette.canvas],
  );

  static const primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppPalette.pinkBlock, Color(0xFFFF829F)],
  );

  static ThemeData get light {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: AppPalette.primary,
          brightness: Brightness.light,
        ).copyWith(
          primary: AppPalette.primary,
          onPrimary: Colors.white,
          secondary: AppPalette.blueInk,
          onSecondary: Colors.white,
          tertiary: AppPalette.peachInk,
          surface: AppPalette.surface,
          onSurface: AppPalette.ink,
          error: AppPalette.roseInk,
          outline: AppPalette.border,
        );
    final baseTextTheme = ThemeData.light().textTheme.apply(
      bodyColor: AppPalette.ink,
      displayColor: AppPalette.ink,
      fontFamily: 'Roboto',
    );

    return ThemeData(
      colorScheme: colorScheme,
      useMaterial3: true,
      scaffoldBackgroundColor: AppPalette.canvas,
      textTheme: baseTextTheme.copyWith(
        headlineLarge: baseTextTheme.headlineLarge?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.8,
        ),
        headlineMedium: baseTextTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
        ),
        headlineSmall: baseTextTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        titleLarge: baseTextTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
        titleMedium: baseTextTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        bodySmall: baseTextTheme.bodySmall?.copyWith(color: AppPalette.muted),
        labelLarge: baseTextTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppPalette.canvas,
        foregroundColor: AppPalette.ink,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppPalette.ink,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppPalette.surface,
        elevation: 1.5,
        margin: const EdgeInsets.only(bottom: 10),
        shadowColor: AppPalette.ink.withValues(alpha: 0.06),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.large),
          side: const BorderSide(color: Colors.white, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppPalette.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 17,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.medium),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.medium),
          borderSide: const BorderSide(color: AppPalette.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.medium),
          borderSide: const BorderSide(color: AppPalette.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.medium),
          borderSide: const BorderSide(color: AppPalette.roseInk),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.medium),
          borderSide: const BorderSide(color: AppPalette.roseInk, width: 1.5),
        ),
        labelStyle: const TextStyle(
          color: AppPalette.muted,
          fontWeight: FontWeight.w600,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          backgroundColor: AppPalette.darkInk,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
          shape: const StadiumBorder(),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(56, 48),
          foregroundColor: AppPalette.primary,
          side: const BorderSide(color: AppPalette.border),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppPalette.primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) => Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppPalette.tealBlock
              : AppPalette.surfaceHigh,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: AppPalette.tealBlock,
        textColor: AppPalette.ink,
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppPalette.lavenderSoft,
        selectedColor: AppPalette.lavender,
        labelStyle: const TextStyle(
          color: AppPalette.ink,
          fontWeight: FontWeight.w600,
        ),
        side: BorderSide.none,
        shape: const StadiumBorder(),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppPalette.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.large),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppPalette.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.extraLarge),
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppPalette.border,
        thickness: 1,
        space: 1,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppPalette.tealBlock,
        linearTrackColor: AppPalette.surfaceHigh,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppPalette.darkInk,
        foregroundColor: Colors.white,
        shape: StadiumBorder(),
      ),
    );
  }
}
