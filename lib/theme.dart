import 'package:flutter/material.dart';

// El aspecto de la app (estilo "oscuro y compacto"). Todos los colores están
// aquí: para cambiar el diseño, este es el sitio.
class AppColors {
  static const background = Color(0xFF0E1113); // fondo de las pantallas
  static const surface = Color(0xFF171B1E); // tarjetas
  static const surfaceHigh = Color(0xFF1F2427); // botones y campos sobre tarjetas
  static const border = Color(0xFF262C30); // bordes y separadores
  static const track = Color(0xFF2E3438); // fondo de las barras de progreso
  static const text = Color(0xFFE9EDEB);
  static const textMuted = Color(0xFF9BA6A1); // textos secundarios (contraste 7:1)
  static const accent = Color(0xFFB5E655); // verde lima
  static const onAccent = Color(0xFF15200A);
  static const error = Color(0xFFFF7A6E);

  // Macros y agua.
  static const protein = Color(0xFFFF7A6E);
  static const carbs = Color(0xFFF5B544);
  static const fat = Color(0xFF6EA8FF);
  static const fiber = Color(0xFF6FCF7A);
  static const water = Color(0xFF6EA8FF);
  static const violet = Color(0xFFC4B5FD);
}

// Números en letra monoespaciada: las cifras quedan alineadas.
const String monoFont = 'IBMPlexMono';

TextStyle monoStyle({double size = 13, FontWeight weight = FontWeight.w500, Color? color}) =>
    TextStyle(fontFamily: monoFont, fontSize: size, fontWeight: weight, color: color);

// Título pequeño en mayúsculas de cada tarjeta ("CALORÍAS", "MACROS"...).
const TextStyle sectionLabelStyle = TextStyle(
  fontSize: 12,
  fontWeight: FontWeight.w600,
  letterSpacing: 0.96,
  color: AppColors.textMuted,
);

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.accent,
    brightness: Brightness.dark,
  ).copyWith(
    primary: AppColors.accent,
    onPrimary: AppColors.onAccent,
    surface: AppColors.surface,
    onSurface: AppColors.text,
    onSurfaceVariant: AppColors.textMuted,
    outline: AppColors.border,
    outlineVariant: AppColors.border,
    error: AppColors.error,
    surfaceContainerLowest: AppColors.background,
    surfaceContainerLow: AppColors.surface,
    surfaceContainer: AppColors.surface,
    surfaceContainerHigh: AppColors.surfaceHigh,
    surfaceContainerHighest: AppColors.track,
  );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'IBMPlexSans',
    scaffoldBackgroundColor: AppColors.background,
  );

  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));

  return base.copyWith(
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      foregroundColor: AppColors.text,
      titleTextStyle: TextStyle(
        fontFamily: 'IBMPlexSans',
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: AppColors.text,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.border, space: 1),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(shape: shape)),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: shape,
        side: const BorderSide(color: Color(0xFF343B40)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(shape: shape)),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceHigh,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: AppColors.surfaceHigh,
      surfaceTintColor: Colors.transparent,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
  );
}
