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
  static ThemeData get claro => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.verdeOscuro,
          primary: AppColors.verdeOscuro,
          surface: AppColors.crema,
        ),
        scaffoldBackgroundColor: AppColors.crema,
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.crema,
          elevation: 0,
          centerTitle: true,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.verdeOscuro,
            minimumSize: const Size.fromHeight(52),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
          ),
        ),
      );
}
