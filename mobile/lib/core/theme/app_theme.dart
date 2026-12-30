import 'package:flutter/material.dart';

abstract final class AppPalette {
  static const primary = Color(0xFF237463);
  static const primaryDark = Color(0xFF176B50);
  static const ink = Color(0xFF172033);
  static const muted = Color(0xFF5B6B82);
  static const canvas = Color(0xFFF0F8FF); // Alice blue
  static const lavender = Color(0xFF9085E8);
  static const lavenderSoft = Color(0xFFE7EEFF);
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
  static const border = Color(0xFFD5E3F2);
  static const surfaceHigh = Color(0xFFDCEBFA);
}

abstract final class AppRadius {
  static const small = 12.0;
  static const medium = 20.0;
  static const large = 28.0;
  static const xLarge = 32.0;
  static const extraLarge = 36.0;
}

class AppTheme {
  AppTheme._();

  static const backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFE3EC), AppPalette.canvas, Color(0xFFDFF3FF)],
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
      fontFamily: 'Plus Jakarta Sans',
    );

    return ThemeData(
      colorScheme: colorScheme,
      useMaterial3: true,
      scaffoldBackgroundColor: AppPalette.canvas,
      textTheme: baseTextTheme.copyWith(
        displayLarge: baseTextTheme.displayLarge?.copyWith(
          fontFamily: 'Rubik',
          fontSize: 44,
          height: 48 / 44,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.75,
        ),
        displayMedium: baseTextTheme.displayMedium?.copyWith(
          fontFamily: 'Rubik',
          fontSize: 36,
          height: 40 / 36,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
        displaySmall: baseTextTheme.displaySmall?.copyWith(
          fontFamily: 'Rubik',
          fontSize: 28,
          height: 32 / 28,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.25,
        ),
        headlineLarge: baseTextTheme.headlineLarge?.copyWith(
          fontFamily: 'Rubik',
          fontSize: 26,
          height: 32 / 26,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.25,
        ),
        headlineMedium: baseTextTheme.headlineMedium?.copyWith(
          fontFamily: 'Rubik',
          fontSize: 20,
          height: 26 / 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.15,
        ),
        headlineSmall: baseTextTheme.headlineSmall?.copyWith(
          fontFamily: 'Rubik',
          fontSize: 18,
          height: 24 / 18,
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
        ),
        titleLarge: baseTextTheme.titleLarge?.copyWith(
          fontSize: 17,
          height: 22 / 17,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: baseTextTheme.titleMedium?.copyWith(
          fontSize: 15,
          height: 20 / 15,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: baseTextTheme.bodyLarge?.copyWith(
          fontSize: 15,
          height: 22 / 15,
          fontWeight: FontWeight.w500,
        ),
        bodyMedium: baseTextTheme.bodyMedium?.copyWith(
          fontSize: 14,
          height: 20 / 14,
          fontWeight: FontWeight.w500,
        ),
        bodySmall: baseTextTheme.bodySmall?.copyWith(
          color: AppPalette.muted,
          fontSize: 12,
          height: 16 / 12,
          fontWeight: FontWeight.w500,
        ),
        labelLarge: baseTextTheme.labelLarge?.copyWith(
          fontSize: 14,
          height: 18 / 14,
          fontWeight: FontWeight.w700,
        ),
        labelMedium: baseTextTheme.labelMedium?.copyWith(
          fontSize: 12,
          height: 16 / 12,
          fontWeight: FontWeight.w700,
        ),
        labelSmall: baseTextTheme.labelSmall?.copyWith(
          fontSize: 12,
          height: 14 / 12,
          fontWeight: FontWeight.w600,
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
          fontSize: 20,
          height: 26 / 20,
          fontFamily: 'Rubik',
          fontWeight: FontWeight.w700,
          letterSpacing: -0.15,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppPalette.surface,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xLarge),
          side: const BorderSide(color: AppPalette.border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Color(0xFFF8FCFF),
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
          textStyle: const TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontWeight: FontWeight.w700,
          ),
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
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: AppPalette.muted,
          selectedBackgroundColor: AppPalette.mint,
          selectedForegroundColor: AppPalette.mintInk,
          side: const BorderSide(color: AppPalette.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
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
        backgroundColor: AppPalette.canvas,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xLarge),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppPalette.canvas,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppPalette.border,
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
