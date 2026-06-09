import 'package:flutter/material.dart';

class AppTheme {
  // Aqua Color Palette
  static const int _primaryColorHex = 0xFF23939A; // Jelly Bean
  static const Color primaryColor = Color(_primaryColorHex);
  
  // Aqua palette colors
  static const Color jellyBean = Color(0xFF23939A); // Primary
  static const Color jaggedIce = Color(0xFFB7E1D7); // Light accent
  static const Color monteCarlo = Color(0xFF86D4BF); // Medium accent
  static const Color viking = Color(0xFF6FBFD6); // Light blue accent

  // Accent colors for dashboard cards to match mobile UI
  static const Color orangeAccent = Color(0xFFFFA726); // For PH Level
  static const Color greenAccent = Color(0xFF66BB6A); // For Nutrient Control
  static final Color cardTextGrey = Colors.grey.shade700; // For card titles & status text

  static const MaterialColor _primarySwatch = MaterialColor(
    _primaryColorHex,
    <int, Color>{
      50: const Color(0xFFF0F9F9), // Very light aqua
      100: const Color(0xFFE6F7F7), // Light aqua
      200: const Color(0xFFB7E1D7), // Jagged Ice
      300: const Color(0xFF86D4BF), // Monte Carlo
      400: const Color(0xFF6FBFD6), // Viking
      500: const Color(_primaryColorHex), // Jelly Bean
      600: const Color(0xFF1F7A7A), // Darker aqua
      700: const Color(0xFF1A6666), // Even darker aqua
      800: const Color(0xFF155252), // Very dark aqua
      900: const Color(0xFF0F3E3E), // Darkest aqua
    },
  );

  static ThemeData get lightTheme {
    // Define a ColorScheme using the aqua color palette
    final ColorScheme aquaColorScheme = ColorScheme.light(
      primary: primaryColor, // Jelly Bean
      onPrimary: Colors.white, // White text on aqua
      primaryContainer: _primarySwatch[100], // Very light aqua
      onPrimaryContainer: _primarySwatch[700], // Dark aqua for contrast
      secondary: _primarySwatch[200]!, // Jagged Ice for secondary
      onSecondary: Colors.black, // Black text on light aqua
      secondaryContainer: _primarySwatch[50], // Even lighter aqua
      onSecondaryContainer: _primarySwatch[600], // Medium-dark aqua
      tertiary: orangeAccent, // Using the orange for tertiary
      onTertiary: Colors.white, // White text on orange
      tertiaryContainer: Color(0xFFFFE0B2), // Lighter orange for containers
      onTertiaryContainer: Color(0xFFE65100), // Darker orange for text
      surface: Colors.white, // White surfaces
      onSurface: Colors.black87, // Slightly softer black text on white surfaces
      background: const Color(0xFFF0F2F5), // Light grey background for a softer look
      onBackground: Colors.black87, // Slightly softer black text on background
      error: Colors.redAccent[700]!, // Standard error color
      onError: Colors.white,
      brightness: Brightness.light,
    );

    return ThemeData(
      colorScheme: aquaColorScheme,
      primarySwatch: _primarySwatch,
      scaffoldBackgroundColor: aquaColorScheme.background,
      appBarTheme: AppBarTheme(
        backgroundColor: aquaColorScheme.primary,
        foregroundColor: aquaColorScheme.onPrimary,
        elevation: 0,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: aquaColorScheme.primary,
          foregroundColor: aquaColorScheme.onPrimary,
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: aquaColorScheme.onSurface.withOpacity(0.2)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: aquaColorScheme.onSurface.withOpacity(0.2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: aquaColorScheme.primary, width: 1.5),
        ),
        filled: true,
        fillColor: aquaColorScheme.surface,
        hintStyle: TextStyle(color: aquaColorScheme.onSurface.withOpacity(0.5)),
      ),
    );
  }

  static ThemeData get darkTheme {
    // Define an explicit dark ColorScheme with aqua palette
    final ColorScheme aquaDarkColorScheme = ColorScheme.dark(
      primary: primaryColor, // Jelly Bean
      onPrimary: Colors.white,
      primaryContainer: _primarySwatch[700], // Darker aqua for dark theme primary container
      onPrimaryContainer: _primarySwatch[100], // Light aqua text on dark aqua container
      secondary: _primarySwatch[300]!, // Monte Carlo for secondary in dark
      onSecondary: Colors.black,
      secondaryContainer: _primarySwatch[800], // Very dark aqua for dark theme secondary container
      onSecondaryContainer: _primarySwatch[200], // Jagged Ice text for contrast
      tertiary: orangeAccent, // Using the orange for tertiary in dark mode
      onTertiary: Colors.black, // Ensure contrast on orange in dark mode
      tertiaryContainer: Color(0xFFE65100), // Darker orange for containers in dark mode
      onTertiaryContainer: Color(0xFFFFE0B2), // Lighter orange text for dark containers
      surface: const Color(0xFF2C3E50), // Darker surface for cards/dialogs
      onSurface: Colors.white,
      background: const Color(0xFF1F2B37), // Dark background
      onBackground: Colors.white,
      error: Colors.redAccent[200]!, // Lighter error for dark mode
      onError: Colors.black,
      brightness: Brightness.dark,
    );

    return ThemeData(
      colorScheme: aquaDarkColorScheme,
      primarySwatch: _primarySwatch,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: aquaDarkColorScheme.background,
      appBarTheme: AppBarTheme(
        backgroundColor: aquaDarkColorScheme.surface,
        foregroundColor: aquaDarkColorScheme.onSurface,
        elevation: 0,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: aquaDarkColorScheme.primary,
          foregroundColor: aquaDarkColorScheme.onPrimary,
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: aquaDarkColorScheme.onSurface.withOpacity(0.3)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: aquaDarkColorScheme.onSurface.withOpacity(0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: aquaDarkColorScheme.primary, width: 1.5),
        ),
        filled: true,
        fillColor: aquaDarkColorScheme.surface.withOpacity(0.5),
        hintStyle: TextStyle(color: aquaDarkColorScheme.onSurface.withOpacity(0.5)),
      ),
    );
  }
}
