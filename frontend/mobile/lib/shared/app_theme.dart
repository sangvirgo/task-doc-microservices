// lib/shared/app_theme.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Vibrant Modern Light Theme — C17 Platform
/// Rich violet-gold branding, luminous gradients, premium typography,
/// and vivid status colors on a crisp white-slate canvas.
class AppColors {
  AppColors._();

  // ── Brand & Gradient Bases ───────────────────────────────────────────────
  static const Color primary = Color(0xFF5B21B6);       // Deep electric violet
  static const Color primaryLight = Color(0xFF7C3AED);  // Vivid purple
  static const Color primaryBright = Color(0xFF8B5CF6); // Soft lavender-violet
  static const Color accent = Color(0xFFF59E0B);         // Golden amber (vivid)
  static const Color accentLight = Color(0xFFFBBF24);    // Bright warm gold
  static const Color accentDeep = Color(0xFFD97706);     // Deep amber
  static const Color slackCyan = Color(0xFF0EA5E9);      // Sky blue (vivid)
  static const Color slackGreen = Color(0xFF10B981);     // Emerald green
  static const Color slackRed = Color(0xFFF43F5E);       // Rose red (vivid)
  static const Color slackPink = Color(0xFFEC4899);      // Vibrant pink

  // ── Crisp Modern Light Canvas & Surfaces ──────────────────────────────────
  static const Color surfaceDarkest = Color(0xFFF5F3FF); // Lavender-tinted canvas
  static const Color surfaceDark = Color(0xFFFFFFFF);    // App bar & navbar (Pure white)
  static const Color surfaceMedium = Color(0xFFFFFFFF);  // Base card surface (Pure white)
  static const Color surfaceLight = Color(0xFFEDE9FE);   // Input surface (Violet-tinted)
  static const Color surfaceHighlight = Color(0xFFDDD6FE); // Active/hover surface

  // ── Card & Border Fill Tokens ────────────────────────────────────────────
  static const Color glassFill = Color(0xFAFFFFFF);
  static const Color glassBorder = Color(0x285B21B6);
  static const Color glassBorderAccent = Color(0x50F59E0B);
  static const Color glassBorderPrimary = Color(0x445B21B6);

  // ── High-Contrast Text Hierarchy ─────────────────────────────────────────
  static const Color textPrimary = Color(0xFF1E1B4B);   // Deep indigo (ultra-crisp)
  static const Color textSecondary = Color(0xFF3730A3); // Indigo 800
  static const Color textMuted = Color(0xFF6B7280);     // Gray 500
  static const Color textInverse = Color(0xFFFFFFFF);

  // ── Status & State Indicators ────────────────────────────────────────────
  static const Color onlineGreen = Color(0xFF10B981);
  static const Color alertRed = Color(0xFFF43F5E);
  static const Color warningOrange = Color(0xFFF59E0B);
  static const Color infoBlue = Color(0xFF0EA5E9);
  static const Color successGreen = Color(0xFF10B981);

  // ── Task status colors ───────────────────────────────────────────────────
  static const Color statusCreated = Color(0xFF6B7280);
  static const Color statusAssigned = Color(0xFF0EA5E9);
  static const Color statusInProgress = Color(0xFF10B981);
  static const Color statusWaitingReview = Color(0xFFF59E0B);
  static const Color statusApproved = Color(0xFF059669);
  static const Color statusNeedRevision = Color(0xFFF97316);
  static const Color statusRejected = Color(0xFFF43F5E);
  static const Color statusCancelled = Color(0xFF9CA3AF);

  // ── Security level colors ────────────────────────────────────────────────
  static const Color secPublic = Color(0xFF10B981);
  static const Color secInternal = Color(0xFF0EA5E9);
  static const Color secConfidential = Color(0xFFF59E0B);
  static const Color secRestricted = Color(0xFFF43F5E);

  // ── Divider & borders ────────────────────────────────────────────────────
  static const Color divider = Color(0xFFDDD6FE);
  static const Color border = Color(0xFFC4B5FD);
}

/// Rich gradients and ambient lighting effects.
class AppGradients {
  AppGradients._();

  static const LinearGradient primaryButton = LinearGradient(
    colors: [Color(0xFF7C3AED), Color(0xFF5B21B6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accentButton = LinearGradient(
    colors: [Color(0xFFFBBF24), Color(0xFFF59E0B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGlass = LinearGradient(
    colors: [Color(0xFFFFFFFF), Color(0xFFF5F3FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroGlow = LinearGradient(
    colors: [Color(0x1A5B21B6), Color(0x0C0EA5E9), Colors.transparent],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient vibriantQuad = LinearGradient(
    colors: [
      Color(0xFF7C3AED), // Violet
      Color(0xFF0EA5E9), // Sky blue
      Color(0xFF10B981), // Emerald
      Color(0xFFF59E0B), // Amber
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient navbarTop = LinearGradient(
    colors: [Color(0xFF7C3AED), Color(0xFF0EA5E9), Color(0xFF10B981)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient appbarBottom = LinearGradient(
    colors: [Color(0xFF5B21B6), Color(0xFF7C3AED), Color(0xFFF59E0B)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}

/// Shadows and glowing ambient illumination.
class AppShadows {
  AppShadows._();

  static List<BoxShadow> get primaryGlow => [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: 0.32),
          blurRadius: 20,
          spreadRadius: 1,
          offset: const Offset(0, 6),
        ),
        BoxShadow(
          color: AppColors.primaryLight.withValues(alpha: 0.18),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ];

  static List<BoxShadow> get accentGlow => [
        BoxShadow(
          color: AppColors.accent.withValues(alpha: 0.32),
          blurRadius: 18,
          spreadRadius: 1,
          offset: const Offset(0, 5),
        ),
      ];

  static List<BoxShadow> get cardElevation => [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: 0.08),
          blurRadius: 18,
          offset: const Offset(0, 5),
        ),
        BoxShadow(
          color: const Color(0xFF1E1B4B).withValues(alpha: 0.04),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ];

  static List<BoxShadow> get cardLight => cardElevation;

  static List<BoxShadow> get navbarShadow => [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: 0.10),
          blurRadius: 24,
          offset: const Offset(0, -6),
        ),
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.05),
          blurRadius: 8,
          offset: const Offset(0, -2),
        ),
      ];
}

class AppTheme {
  AppTheme._();

  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        onPrimary: Colors.white,
        secondary: AppColors.accent,
        onSecondary: Colors.white,
        surface: AppColors.surfaceMedium,
        onSurface: AppColors.textPrimary,
        error: AppColors.alertRed,
        outline: AppColors.border,
      ),
      scaffoldBackgroundColor: AppColors.surfaceDarkest,
    );

    return base.copyWith(
      textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      ),

      // ── App Bar ────────────────────────────────────────────────────────
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surfaceDark,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w800,
          fontSize: 21,
          letterSpacing: -0.4,
          color: AppColors.textPrimary,
        ),
        iconTheme: const IconThemeData(color: AppColors.primary, size: 24),
        surfaceTintColor: Colors.transparent,
      ),

      // ── Bottom Navigation ──────────────────────────────────────────────
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.surfaceDark,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textMuted,
        selectedLabelStyle: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w800,
          fontSize: 13,
          letterSpacing: 0.2,
        ),
        unselectedLabelStyle: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w500,
          fontSize: 12,
        ),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),

      // ── Cards ─────────────────────────────────────────────────────────
      cardTheme: CardThemeData(
        color: AppColors.surfaceMedium,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border, width: 1.2),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),

      // ── Input Decoration ───────────────────────────────────────────────
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.border, width: 1.4),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.border, width: 1.4),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primary, width: 2.2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.alertRed, width: 1.8),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.alertRed, width: 2.2),
        ),
        hintStyle: GoogleFonts.plusJakartaSans(
          color: AppColors.textMuted,
          fontSize: 15.5,
          fontWeight: FontWeight.w500,
        ),
        labelStyle: GoogleFonts.plusJakartaSans(
          color: AppColors.textSecondary,
          fontSize: 15.5,
          fontWeight: FontWeight.w600,
        ),
        floatingLabelStyle: GoogleFonts.plusJakartaSans(
          color: AppColors.primary,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        prefixIconColor: AppColors.primary,
        suffixIconColor: AppColors.textMuted,
      ),

      // ── Elevated Button ────────────────────────────────────────────────
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 4,
          shadowColor: AppColors.primary.withValues(alpha: 0.35),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w800,
            fontSize: 16,
            letterSpacing: 0.4,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          minimumSize: const Size(double.infinity, 54),
        ),
      ),

      // ── Text Button ───────────────────────────────────────────────────
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        ),
      ),

      // ── Outlined Button ───────────────────────────────────────────────
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.border, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        ),
      ),

      // ── Chip ──────────────────────────────────────────────────────────
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceLight,
        labelStyle: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w700,
          fontSize: 13,
          color: AppColors.primary,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        side: const BorderSide(color: AppColors.border, width: 1),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        elevation: 0,
        selectedColor: AppColors.primary.withValues(alpha: 0.12),
      ),

      // ── List Tile ─────────────────────────────────────────────────────
      listTileTheme: const ListTileThemeData(
        tileColor: Colors.transparent,
        iconColor: AppColors.primary,
        textColor: AppColors.textPrimary,
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        titleTextStyle: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
        subtitleTextStyle: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          color: AppColors.textMuted,
        ),
      ),

      // ── Divider ───────────────────────────────────────────────────────
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 0,
      ),

      // ── Snack Bar ─────────────────────────────────────────────────────
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF1E1B4B),
        contentTextStyle: GoogleFonts.plusJakartaSans(
          color: Colors.white,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        elevation: 10,
      ),

      // ── Icon ─────────────────────────────────────────────────────────
      iconTheme: const IconThemeData(color: AppColors.primary, size: 22),

      // ── Tab Bar ──────────────────────────────────────────────────────
      tabBarTheme: TabBarThemeData(
        indicatorColor: AppColors.primary,
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: AppColors.primary,
        unselectedLabelColor: AppColors.textMuted,
        labelStyle: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w800,
          fontSize: 14,
        ),
        unselectedLabelStyle: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w500,
          fontSize: 14,
        ),
        overlayColor: WidgetStateProperty.all(
          AppColors.primary.withValues(alpha: 0.06),
        ),
      ),

      // ── Dialog ───────────────────────────────────────────────────────
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surfaceMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        elevation: 16,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: AppColors.textPrimary,
        ),
        contentTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary,
        ),
      ),

      // ── BottomSheet ───────────────────────────────────────────────────
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surfaceMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        elevation: 16,
      ),
    );
  }

  // Backward compatibility alias for dark theme if needed
  static ThemeData get dark => light;
}
