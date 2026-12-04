import 'package:flutter/material.dart';

class AppColors {
  static const verdeOscuro = Color(0xFF1F4D3A);
  static const verdeMenta = Color(0xFFCFE8D5);
  static const lima = Color(0xFFE4F7B0);
  static const crema = Color(0xFFF6F5EE);
  static const proteina = Color(0xFF6C8EE6);
  static const carbo = Color(0xFFF2A7C3);
  static const grasa = Color(0xFFF0B35A);
  static const alerta = Color(0xFFD9822B);
}

class AppTheme {
  static ThemeData get claro => _crear(Brightness.light);
  static ThemeData get oscuro => _crear(Brightness.dark);

  static ThemeData _crear(Brightness brillo) {
    final oscuro = brillo == Brightness.dark;
    final colores = ColorScheme.fromSeed(
      seedColor: AppColors.verdeOscuro,
      brightness: brillo,
      primary: oscuro ? const Color(0xFF9DD9B5) : AppColors.verdeOscuro,
      surface: oscuro ? const Color(0xFF141B17) : AppColors.crema,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colores,
      scaffoldBackgroundColor: colores.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: colores.surface,
        foregroundColor: colores.onSurface,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: colores.surfaceContainerLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colores.surface,
        indicatorColor: colores.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colores.surfaceContainerHighest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colores.primary, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
      ),
    );
  }
}
