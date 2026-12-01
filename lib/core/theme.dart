import 'package:flutter/material.dart';

/// ألوان الهوية الجديدة: أزرق سماوي احترافي (Sky Blue) على خلفية فاتحة
class AppColors {
  // الهوية الأساسية
  static const primary = Color(0xFF0EA5E9); // سماوي
  static const primaryDeep = Color(0xFF0284C7); // أزرق عميق (الأزرار والإجراءات)
  static const sky = Color(0xFFE0F2FE); // سماوي فاتح
  static const bg = Color(0xFFF4FAFE); // الخلفية
  static const surface = Color(0xFFFFFFFF); // البطاقات
  static const navy = Color(0xFF0F172A); // النص الغامق
  static const slate = Color(0xFF64748B); // النص الثانوي
  static const line = Color(0xFFE2E8F0); // الحدود

  // حالات
  static const success = Color(0xFF16A34A);
  static const danger = Color(0xFFDC2626);
  static const warning = Color(0xFFF59E0B);
  static const info = Color(0xFF0EA5E9);
  static const purple = Color(0xFF7C3AED);
  static const teal = Color(0xFF0D9488);

  // شركات الاتصال (هوية ثابتة)
  static const asiacell = Color(0xFFE5202E);
  static const zain = Color(0xFF7B2D8E);

  // أسماء سابقة (توافق) — أُعيد توجيهها للهوية الجديدة
  static const gold = primaryDeep; // اللون المميِّز للعلامة ← أزرق عميق
  static const goldDeep = Color(0xFF0369A1);
  static const goldSoft = sky;
  static const ink = navy; // النص الغامق / كان خلفية داكنة
  static const inkSurface = Color(0xFF0B1220);
  static const inkCard = Color(0xFF0F1A2E);
  static const inkLine = Color(0xFF1E293B);
  static const paper = bg;
  static const paperCard = surface;
  static const paperLine = line;
}

class AppTheme {
  static const fontFamily = 'Tajawal';

  static ThemeData dark() => _build(Brightness.dark);
  static ThemeData light() => _build(Brightness.light);

  static ThemeData _build(Brightness b) {
    final isDark = b == Brightness.dark;
    final scheme = ColorScheme(
      brightness: b,
      primary: isDark ? AppColors.primary : AppColors.primaryDeep,
      onPrimary: Colors.white,
      primaryContainer: isDark ? const Color(0xFF0B3A52) : AppColors.sky,
      onPrimaryContainer: isDark ? AppColors.sky : const Color(0xFF0C4A6E),
      secondary: AppColors.primary,
      onSecondary: Colors.white,
      error: AppColors.danger,
      onError: Colors.white,
      surface: isDark ? AppColors.inkSurface : AppColors.bg,
      onSurface: isDark ? const Color(0xFFE6EEF5) : AppColors.navy,
      surfaceContainerLowest: isDark ? const Color(0xFF070C14) : Colors.white,
      surfaceContainerLow: isDark ? const Color(0xFF0E1726) : const Color(0xFFFBFDFF),
      surfaceContainer: isDark ? AppColors.inkCard : Colors.white,
      surfaceContainerHigh: isDark ? const Color(0xFF16233A) : const Color(0xFFEDF5FB),
      surfaceContainerHighest: isDark ? const Color(0xFF1D2D47) : const Color(0xFFE1EDF6),
      onSurfaceVariant: isDark ? const Color(0xFF94A3B8) : AppColors.slate,
      outline: isDark ? AppColors.inkLine : AppColors.line,
      outlineVariant: isDark ? const Color(0xFF17283F) : const Color(0xFFEEF4F9),
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: b,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: isDark ? AppColors.ink : AppColors.paper,
      splashFactory: InkSparkle.splashFactory,
    );

    final radius = BorderRadius.circular(16);
    return base.copyWith(
      textTheme: base.textTheme.apply(
        fontFamily: fontFamily,
        bodyColor: scheme.onSurface,
        displayColor: scheme.onSurface,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainer,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outline.withValues(alpha: .6)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHigh.withValues(alpha: isDark ? .6 : 1),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: scheme.outline.withValues(alpha: .5)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        labelStyle: TextStyle(color: scheme.onSurfaceVariant),
        hintStyle: TextStyle(color: scheme.onSurfaceVariant.withValues(alpha: .7)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w800, fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: RoundedRectangleBorder(borderRadius: radius),
          side: BorderSide(color: scheme.outline),
          textStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w700),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide(color: scheme.outline),
        labelStyle: TextStyle(fontFamily: fontFamily, color: scheme.onSurface, fontWeight: FontWeight.w600),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? const Color(0xFF2A323D) : const Color(0xFF1C1B18),
        contentTextStyle: const TextStyle(fontFamily: fontFamily, color: Colors.white, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
      dividerTheme: DividerThemeData(color: scheme.outline.withValues(alpha: .5), space: 1),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? AppColors.inkSurface : Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primary.withValues(alpha: .18),
        height: 70,
        labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
              fontFamily: fontFamily,
              fontSize: 12,
              fontWeight: s.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
              color: s.contains(WidgetState.selected) ? scheme.primary : scheme.onSurfaceVariant,
            )),
        iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
              color: s.contains(WidgetState.selected) ? scheme.primary : scheme.onSurfaceVariant,
            )),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: scheme.onPrimary,
        unselectedLabelColor: scheme.onSurfaceVariant,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w800, fontSize: 15),
        unselectedLabelStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w600, fontSize: 15),
        indicator: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(14)),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      }),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        extendedTextStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w800, fontSize: 15),
      ),
    );
  }
}
