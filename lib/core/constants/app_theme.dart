import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ══════════════════════════════════════════════════════════════════════════════
// ZEALCHAT COLOR SYSTEM - Based on Official Brand Design
// ══════════════════════════════════════════════════════════════════════════════
// Deep purple/violet primary with vibrant teal accents for modern messaging

class AppColors {
  // ── Primary Brand Colors (From ZealChat Design) ─────────────────────────
  static const primary = Color(0xFF6C4DFF);       // Vibrant purple (logo, buttons)
  static const primaryDark = Color(0xFF5538E8);   // Darker purple (pressed states)
  static const primaryLight = Color(0xFF8B75FF);  // Lighter purple (highlights)
  
  // ── Secondary & Accent Colors ───────────────────────────────────────────
  static const secondary = Color(0xFF00D9A0);     // Vibrant teal/green (accent)
  static const accent = Color(0xFF00E5A8);        // Bright green (success, online)
  static const accentBlue = Color(0xFF4A9FFF);    // Bright blue (info, links)
  
  // ── Semantic Colors ─────────────────────────────────────────────────────
  static const success = Color(0xFF00E5A8);       // Bright green
  static const warning = Color(0xFFFFB020);       // Orange
  static const danger = Color(0xFFFF4D6D);        // Pink-red
  static const error = Color(0xFFFF4D6D);         // Alias for danger
  static const info = Color(0xFF4A9FFF);          // Bright blue
  static const online = Color(0xFF00E5A8);        // Online status indicator
  
  // ── Dark Mode Backgrounds (From Design) ─────────────────────────────────
  static const bgDark = Color(0xFF0A0E27);        // Deep dark navy (main background)
  static const surfaceDark = Color(0xFF141824);   // Card/surface dark
  static const cardDark = Color(0xFF1A1F3A);      // Elevated card dark
  static const chatBgDark = Color(0xFF0D1117);    // Chat background overlay
  
  // ── Light Mode Backgrounds ──────────────────────────────────────────────
  static const bgLight = Color(0xFFF5F7FA);       // Very light blue-grey
  static const surfaceLight = Color(0xFFFFFFFF);  // Pure white surface
  static const cardLight = Color(0xFFFFFFFF);     // Pure white cards
  
  // ── Borders ─────────────────────────────────────────────────────────────
  static const borderLight = Color(0xFFE5E9F2);   // Light mode borders
  static const borderDark = Color(0xFF262D45);    // Dark mode borders (subtle)
  
  // ── Text Colors (Dark Mode) ─────────────────────────────────────────────
  static const textPrimaryDark = Color(0xFFF8FAFF);   // Almost white
  static const textSecondaryDark = Color(0xFF8A92A6); // Muted blue-grey
  static const textTertiaryDark = Color(0xFF5A6278);  // Even more muted
  
  // ── Text Colors (Light Mode) ────────────────────────────────────────────
  static const textPrimary = Color(0xFF0D1117);       // Deep navy-black
  static const textSecondary = Color(0xFF5A6278);     // Medium grey
  static const textHint = Color(0xFF8A92A6);          // Light grey
  
  // ── Chat Bubble Colors ──────────────────────────────────────────────────
  static const chatBubbleSent = Color(0xFF6C4DFF);        // Primary purple (sent)
  static const chatBubbleReceived = Color(0xFF1A1F3A);   // Dark surface (received - dark mode)
  static const chatBubbleSentDark = Color(0xFF6C4DFF);   // Primary purple (sent - dark mode)
  static const chatBubbleReceivedDark = Color(0xFF1A1F3A); // Dark navy (received - dark mode)
  static const chatBubbleSentLight = Color(0xFF6C4DFF);  // Primary purple (sent - light mode)
  static const chatBubbleReceivedLight = Color(0xFFF0F4F8); // Light grey (received - light mode)
  
  // ── Brand Gradients (From Design) ───────────────────────────────────────
  static const gradientPrimary = LinearGradient(
    colors: [Color(0xFF6C4DFF), Color(0xFF8B75FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const gradientButton = LinearGradient(
    colors: [Color(0xFF6C4DFF), Color(0xFF00D9A0)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
  
  static const gradientWallet = LinearGradient(
    colors: [Color(0xFF5538E8), Color(0xFF6C4DFF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const gradientCard = LinearGradient(
    colors: [Color(0xFF141824), Color(0xFF1A1F3A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const gradientHero = LinearGradient(
    colors: [Color(0xFF0A0E27), Color(0xFF1A1F3A), Color(0xFF2A3154)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  
  // ── Shadows ─────────────────────────────────────────────────────────────
  static List<BoxShadow> get cardShadowLight => [
    BoxShadow(
      color: const Color(0xFF6C4DFF).withValues(alpha: 0.08),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];
  
  static List<BoxShadow> get cardShadowDark => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.5),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];
  
  static List<BoxShadow> get softShadow => [
    BoxShadow(
      color: const Color(0xFF6C4DFF).withValues(alpha: 0.06),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];
  
  static List<BoxShadow> get primaryGlow => [
    BoxShadow(
      color: const Color(0xFF6C4DFF).withValues(alpha: 0.4),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ];
  
  // ── Backward Compatibility ──────────────────────────────────────────────
  static const primarySurface = Color(0xFFF5F7FA);
  static const primarySurfaceDark = Color(0xFF141824);
}

// ══════════════════════════════════════════════════════════════════════════════
// APPTHEME - BACKWARD COMPATIBILITY & THEME DATA
// ══════════════════════════════════════════════════════════════════════════════

class AppTheme {
  // Backward compatibility aliases
  static const Color primaryColor = AppColors.primary;       // Violet
  static const Color secondaryColor = AppColors.secondary;   // Cyan
  static const Color successColor = AppColors.success;       // Green
  static const Color dangerColor = AppColors.danger;         // Pink-red
  static const Color warningColor = AppColors.warning;       // Orange
  static const Color infoColor = AppColors.info;             // Cyan

  static const Color surfaceLight = AppColors.surfaceLight;
  static const Color backgroundLight = AppColors.bgLight;
  static const Color cardLight = AppColors.cardLight;
  static const Color surfaceDark = AppColors.surfaceDark;
  static const Color backgroundDark = AppColors.bgDark;
  static const Color cardDark = AppColors.cardDark;

  // Gradient helpers
  static LinearGradient get primaryGradient => AppColors.gradientPrimary;
  static LinearGradient get buttonGradient => AppColors.gradientButton;
  static LinearGradient get walletGradient => AppColors.gradientWallet;
  static List<BoxShadow> get cardShadow => AppColors.cardShadowLight;
  static List<BoxShadow> get softShadow => AppColors.softShadow;
  static List<BoxShadow> get primaryGlow => AppColors.primaryGlow;

  // ══════════════════════════════════════════════════════════════════════════
  // LIGHT THEME - ZEALCHAT
  // ══════════════════════════════════════════════════════════════════════════
  static ThemeData get lightTheme {
    const cs = ColorScheme.light(
      primary: AppColors.primary,              // Violet
      secondary: AppColors.secondary,          // Cyan
      tertiary: AppColors.accent,              // Green
      surface: AppColors.surfaceLight,
      surfaceContainerHighest: AppColors.cardLight,
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onSurface: AppColors.textPrimary,
      outline: AppColors.borderLight,
      error: AppColors.danger,                 // Pink-red
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: cs,
      scaffoldBackgroundColor: AppColors.bgLight,
      // fontFamily: 'Inter', // Removed - using default Flutter font
      fontFamilyFallback: const <String>[], // Force default fonts
      brightness: Brightness.light,
      
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surfaceLight,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
          // fontFamily: 'Inter', // Removed
        ),
        iconTheme: IconThemeData(color: AppColors.textPrimary, size: 24),
        actionsIconTheme: IconThemeData(color: AppColors.primary, size: 24),
      ),
      
      cardTheme: CardThemeData(
        color: AppColors.cardLight,
        elevation: 0,
        shadowColor: AppColors.primary.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.borderLight, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shadowColor: AppColors.primary.withValues(alpha: 0.3),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
            // fontFamily: 'Inter', // Removed
          ),
        ),
      ),
      
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            // fontFamily: 'Inter', // Removed
          ),
        ),
      ),
      
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderLight, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderLight, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.danger, width: 1),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 15),
        labelStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 15),
      ),
      
      dividerTheme: const DividerThemeData(
        color: AppColors.borderLight,
        thickness: 1,
        space: 1,
      ),
      
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        minLeadingWidth: 0,
        dense: false,
      ),
      
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.primaryLight.withValues(alpha: 0.1),
        selectedColor: AppColors.primary,
        labelStyle: const TextStyle(
          fontSize: 14,
          // fontFamily: 'Inter', // Removed
          fontWeight: FontWeight.w500,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        side: BorderSide.none,
      ),
      
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.surfaceLight,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textSecondary,
        elevation: 8,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          // fontFamily: 'Inter', // Removed
        ),
        unselectedLabelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          // fontFamily: 'Inter', // Removed
        ),
      ),
      
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // DARK THEME - ZEALCHAT (Based on Official Design)
  // ══════════════════════════════════════════════════════════════════════════
  static ThemeData get darkTheme {
    const cs = ColorScheme.dark(
      primary: AppColors.primary,              // Vibrant purple
      secondary: AppColors.secondary,          // Vibrant teal
      tertiary: AppColors.accent,              // Bright green
      surface: AppColors.surfaceDark,
      surfaceContainerHighest: AppColors.cardDark,
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onSurface: AppColors.textPrimaryDark,
      outline: AppColors.borderDark,
      error: AppColors.danger,                 // Pink-red
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: cs,
      scaffoldBackgroundColor: AppColors.bgDark,  // Deep dark navy
      // fontFamily: 'Inter', // Removed - using default Flutter font
      fontFamilyFallback: const <String>[], // Force default fonts
      brightness: Brightness.dark,
      
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.bgDark,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        titleTextStyle: TextStyle(
          color: AppColors.textPrimaryDark,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
          // fontFamily: 'Inter', // Removed
        ),
        iconTheme: IconThemeData(color: AppColors.textPrimaryDark, size: 24),
        actionsIconTheme: IconThemeData(color: AppColors.primary, size: 24),
      ),
      
      cardTheme: CardThemeData(
        color: AppColors.cardDark,
        elevation: 0,
        shadowColor: Colors.black.withValues(alpha: 0.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.borderDark, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shadowColor: AppColors.primary.withValues(alpha: 0.4),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
            // fontFamily: 'Inter', // Removed
          ),
        ),
      ),
      
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            // fontFamily: 'Inter', // Removed
          ),
        ),
      ),
      
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceDark,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderDark, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderDark, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.danger, width: 1),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: const TextStyle(color: AppColors.textSecondaryDark, fontSize: 15),
        labelStyle: const TextStyle(color: AppColors.textSecondaryDark, fontSize: 15),
      ),
      
      dividerTheme: const DividerThemeData(
        color: AppColors.borderDark,
        thickness: 1,
        space: 1,
      ),
      
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        minLeadingWidth: 0,
        dense: false,
        tileColor: Colors.transparent,
      ),
      
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.primaryLight.withValues(alpha: 0.15),
        selectedColor: AppColors.primary,
        labelStyle: const TextStyle(
          fontSize: 14,
          // fontFamily: 'Inter', // Removed
          fontWeight: FontWeight.w500,
          color: AppColors.textPrimaryDark,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        side: BorderSide.none,
      ),
      
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.surfaceDark,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textSecondaryDark,
        elevation: 8,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          // fontFamily: 'Inter', // Removed
        ),
        unselectedLabelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          // fontFamily: 'Inter', // Removed
        ),
      ),
      
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
