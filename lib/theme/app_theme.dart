import 'package:material_ui/material_ui.dart';

class AppAccent {
  const AppAccent(this.name, this.seedColor);
  final String name;
  final Color seedColor;
}

const List<AppAccent> kAppAccents = [
  AppAccent('Esmeralda', Color(0xFF0F9F7A)),
  AppAccent('Índigo', Color(0xFF4F46E5)),
  AppAccent('Oceano', Color(0xFF0284C7)),
  AppAccent('Terracota', Color(0xFFD95D39)),
  AppAccent('Ameixa', Color(0xFF9333EA)),
];

class AppTheme {
  static ThemeData light(Color seed) {
    const surfaceBg = Color(0xFFF6F5F1);
    const cardColor = Color(0xFFFFFFFF);
    const subtleBorder = Color(0xFFE7E5DE);
    const inkPrimary = Color(0xFF17191C);
    const inkMuted = Color(0xFF66707A);

    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
      surface: surfaceBg,
    ).copyWith(
      primary: seed,
      surface: surfaceBg,
      surfaceContainerLowest: cardColor,
      surfaceContainerLow: const Color(0xFFFBFAF7),
      surfaceContainer: const Color(0xFFEFEDE7),
      surfaceContainerHigh: const Color(0xFFE7E4DC),
      outlineVariant: subtleBorder,
      onSurface: inkPrimary,
      onSurfaceVariant: inkMuted,
    );

    return _build(scheme, scaffoldBg: surfaceBg, cardBg: cardColor, border: subtleBorder);
  }

  static ThemeData dark(Color seed) {
    const surfaceBg = Color(0xFF0F1214);
    const cardColor = Color(0xFF181C20);
    const subtleBorder = Color(0xFF282E35);
    const inkPrimary = Color(0xFFF1F3F5);
    const inkMuted = Color(0xFF9AA3AD);

    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
      surface: surfaceBg,
    ).copyWith(
      surface: surfaceBg,
      surfaceContainerLowest: cardColor,
      surfaceContainerLow: const Color(0xFF15191D),
      surfaceContainer: const Color(0xFF1E2328),
      surfaceContainerHigh: const Color(0xFF252B31),
      outlineVariant: subtleBorder,
      onSurface: inkPrimary,
      onSurfaceVariant: inkMuted,
    );

    return _build(scheme, scaffoldBg: surfaceBg, cardBg: cardColor, border: subtleBorder);
  }

  static ThemeData _build(
    ColorScheme scheme, {
    required Color scaffoldBg,
    required Color cardBg,
    required Color border,
  }) {
    final isDark = scheme.brightness == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBg,
      fontFamily: 'Roboto',
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: border, width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardBg,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primary.withValues(alpha: isDark ? 0.22 : 0.14),
        height: 70,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 23,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF1F252B) : const Color(0xFFF3F1EC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cardBg,
        selectedColor: scheme.primary.withValues(alpha: isDark ? 0.25 : 0.14),
        side: BorderSide(color: border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        labelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardBg,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
