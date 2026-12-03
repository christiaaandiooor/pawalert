import 'package:flutter/material.dart';

// ---------------------------------------------------------------------------
// Paleta de colores (clara y oscura)
// ---------------------------------------------------------------------------
// main.dart cambia [isDark] cuando cambia el tema y vuelve a dibujar toda la
// app, así que cada pantalla toma automáticamente los colores correctos.
class AppColors {
  static bool isDark = false;

  static Color _pick(int light, int dark) => Color(isDark ? dark : light);

  static Color get background => _pick(0xFFFDFBF7, 0xFF181612);
  static Color get surface => _pick(0xFFF5EBDA, 0xFF26221C);
  static Color get surfaceBorder => _pick(0xFFE6D8C0, 0xFF3A342B);
  // Relleno de los campos de texto.
  static Color get field => _pick(0xFFFFFFFF, 0xFF201D18);
  static Color get primary => _pick(0xFFD96B27, 0xFFE8813F);
  // Verde oscuro para íconos y textos secundarios (claro en modo oscuro).
  static Color get dark => _pick(0xFF3D4A2C, 0xFFC5D6AE);
  // Fondo verde oscuro para botones y avisos (igual en ambos modos).
  static Color get darkFill => _pick(0xFF3D4A2C, 0xFF4A5A35);
  static Color get text => _pick(0xFF1F1D1B, 0xFFF3EEE6);
  static Color get textMuted => _pick(0xFF8A7F73, 0xFFA99E91);
  static Color get label => _pick(0xFF7A3B12, 0xFFEFA574);
  static Color get lostBg => _pick(0xFFFDE2DD, 0xFF47231E);
  static Color get lostFg => _pick(0xFFB3382C, 0xFFFF9C8F);
  static Color get seenBg => _pick(0xFFE3F2D9, 0xFF25351D);
  static Color get seenFg => _pick(0xFF3F6B2A, 0xFFA5D68A);
  static Color get seenBorder => _pick(0xFFBFDDAE, 0xFF3F5A30);
  static Color get foundBg => _pick(0xFFDDEBF7, 0xFF1C2F40);
  static Color get foundFg => _pick(0xFF2C5F8A, 0xFF9DC9EF);

  static ThemeData theme(Brightness brightness) {
    final wasDark = isDark;
    isDark = brightness == Brightness.dark;
    final data = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFD96B27),
        brightness: brightness,
        primary: primary,
        surface: background,
      ),
      dialogTheme: DialogThemeData(backgroundColor: background),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: background),
    );
    isDark = wasDark;
    return data;
  }
}
