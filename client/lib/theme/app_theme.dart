import 'package:flutter/material.dart';

class AppColors {
  // Brand & chrome
  static const navy = Color(0xFF071A2F);
  static const primary = Color(0xFF00529B);
  static const primaryHover = Color(0xFF003E78);
  static const ecoGreen = Color(0xFF6AE061);

  // Surfaces & hairlines
  static const canvas = Color(0xFFF4F6F9);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFF8FAFC);
  static const border = Color(0xFFE2E8F0);
  static const rowDivider = Color(0xFFF1F5F9);
  static const inputBorder = Color(0xFFCBD5E1);

  // Text
  static const ink = Color(0xFF0F172A);
  static const textSecondary = Color(0xFF475569);
  static const textMuted = Color(0xFF64748B);
  static const sidebarMuted = Color(0xFF94A3B8);

  // Semantic status tokens
  static const successBg = Color(0xFFECFDF5);
  static const successText = Color(0xFF047857);
  static const infoBg = Color(0xFFF0F9FF);
  static const infoText = Color(0xFF00529B);
  static const warningBg = Color(0xFFFFFBEB);
  static const warningText = Color(0xFFB45309);
  static const dangerBg = Color(0xFFFEF2F2);
  static const dangerText = Color(0xFFB91C1C);
  static const dangerBorder = Color(0xFFFECACA);
  static const neutralBg = Color(0xFFF1F5F9);
  static const neutralText = Color(0xFF475569);
}

class AppTheme {
  static const String fontSans = 'Inter';
  static const String fontMono = 'JetBrains Mono';

  static TextStyle mono({
    double size = 12,
    FontWeight weight = FontWeight.w600,
    Color color = AppColors.primary,
  }) {
    return TextStyle(
      fontFamily: fontMono,
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: -0.2,
    );
  }

  static ThemeData build() {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: fontSans,
      scaffoldBackgroundColor: AppColors.canvas,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        onPrimary: Colors.white,
        surface: AppColors.surface,
        onSurface: AppColors.ink,
        outline: AppColors.border,
        outlineVariant: AppColors.border,
      ),
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        fontFamily: fontSans,
        bodyColor: AppColors.ink,
        displayColor: AppColors.ink,
      ),
      dividerColor: AppColors.border,
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 12.5, fontWeight: FontWeight.w400),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.inputBorder, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.inputBorder, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          minimumSize: const Size(0, 38),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(fontFamily: fontSans, fontSize: 12.5, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textSecondary,
          backgroundColor: Colors.white,
          side: const BorderSide(color: AppColors.inputBorder),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          minimumSize: const Size(0, 36),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(fontFamily: fontSans, fontSize: 12.5, fontWeight: FontWeight.w500),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          textStyle: const TextStyle(fontFamily: fontSans, fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        side: const BorderSide(color: AppColors.inputBorder, width: 1.2),
      ),
    );
  }
}
