import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Status bar (time, battery) with white icons: for purple headers, photos
/// and dark screens.
const lightBars = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: Colors.white,
  systemNavigationBarIconBrightness: Brightness.dark,
);

/// Status bar with dark icons: for white and light screens.
const darkBars = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
  systemNavigationBarColor: Colors.white,
  systemNavigationBarIconBrightness: Brightness.dark,
);

/// Badel brand colours: deep indigo-violet (modern, trustworthy) with a warm
/// pink-to-fuchsia accent (the "swap" spark).
class AppColors {
  static const primary = Color(0xFF5B3DF5);
  static const primaryDark = Color(0xFF2E1A87);
  static const primaryLight = Color(0xFF9B7BFF);
  static const mint = Color(0xFFEEE9FF);
  static const accent = Color(0xFFF0479B);
  static const coral = Color(0xFFFF4F7B);
  static const background = Color(0xFFF6F4FC);
  static const ink = Color(0xFF1A1630);
  static const muted = Color(0xFF6E6987);
  static const line = Color(0xFFE7E2F5);
  static const danger = Color(0xFFE5484D);
  static const success = Color(0xFF12B76A);

  static const brandGradient = LinearGradient(
    colors: [Color(0xFF1C0D5A), Color(0xFF4529D9), Color(0xFF7B45FF), Color(0xFFB44CF0)],
    stops: [0, 0.4, 0.78, 1],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const actionGradient = LinearGradient(
    colors: [Color(0xFF5B3DF5), Color(0xFF8B4DFF), Color(0xFFA84CF5)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  /// Soft tinted text on light accent boxes (tips, demo banner).
  static const warmInk = Color(0xFFBE185D);
  static const navIdle = Color(0xFFA9A3C2);

  static const warmGradient = LinearGradient(
    colors: [Color(0xFFFF6CAB), Color(0xFFC33CF5)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.primary,
    secondary: AppColors.accent,
    surface: Colors.white,
    error: AppColors.danger,
  );
  final base = ThemeData(colorScheme: scheme);
  // Emoji fallback: the phone's own emoji font is used anyway; the named one
  // only matters for the showcase renders on a computer.
  final text = base.textTheme.apply(
    fontFamily: 'Cairo',
    fontFamilyFallback: const ['EmojiFallback'],
    bodyColor: AppColors.ink,
    displayColor: AppColors.ink,
  );
  final radius = BorderRadius.circular(16);
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    fontFamily: 'Cairo',
    textTheme: text,
    appBarTheme: AppBarTheme(
      systemOverlayStyle: darkBars,
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      foregroundColor: AppColors.ink,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w800, fontSize: 18),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      hintStyle: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w500),
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: AppColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: AppColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: AppColors.danger),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      constraints: const BoxConstraints(minWidth: 280, maxWidth: 440),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      // New pages rise in over a page that stays still (nothing below moves).
      builders: {TargetPlatform.android: FadeUpwardsPageTransitionsBuilder()},
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      side: BorderSide.none,
    ),
  );
}

/// Soft coloured shadow used under cards.
List<BoxShadow> softShadow([Color color = AppColors.primary, double strength = 1]) => [
  BoxShadow(
    color: color.withValues(alpha: 0.10 * strength),
    blurRadius: 20,
    offset: const Offset(0, 8),
  ),
];

/// Purple strip behind the status bar with white icons, so the time and
/// battery stay readable when a page scrolls under it.
class StatusBarStrip extends StatelessWidget {
  const StatusBarStrip({super.key});

  @override
  Widget build(BuildContext context) => Positioned(
    top: 0,
    left: 0,
    right: 0,
    height: MediaQuery.paddingOf(context).top,
    child: const AnnotatedRegion<SystemUiOverlayStyle>(
      value: lightBars,
      child: DecoratedBox(decoration: BoxDecoration(gradient: AppColors.brandGradient)),
    ),
  );
}
