

import 'package:flutter/material.dart';

class AppTheme {
  
  static const Color primary = Color(
    0xFF1A6B4A,
  ); 
  static const Color primaryLight = Color(0xFF2E9E6E);
  static const Color accent = Color(0xFFE8A838); 
  static const Color background = Color(
    0xFFF5F7F2,
  ); 
  static const Color surface = Color(0xFFFFFFFF);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1C2B20);
  static const Color textSecondary = Color(0xFF6B7C72);
  static const Color divider = Color(0xFFE4EAE7);
  static const Color error = Color(0xFFD9534F);
  static const Color success = Color(0xFF3CB371);

 
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF1A6B4A), Color(0xFF2E9E6E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static ThemeData get lightTheme => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: primary,
      primary: primary,
      secondary: accent,
      background: background,
      surface: surface,
      error: error,
    ),
    scaffoldBackgroundColor: background,
    fontFamily: 'Roboto',

    // AppBar
    appBarTheme: const AppBarTheme(
      backgroundColor: primary,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    ),

    // Card
    cardTheme: CardThemeData(
      color: cardBg,
      elevation: 2,
      shadowColor: primary.withOpacity(0.12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),

    // ElevatedButton
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.3,
        ),
      ),
    ),

    // OutlinedButton
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: primary,
        side: const BorderSide(color: primary, width: 1.5),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),

    // InputDecoration
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: divider),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: divider),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primary, width: 1.8),
      ),
      hintStyle: const TextStyle(color: textSecondary, fontSize: 14),
    ),

    // BottomNavigationBar
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: surface,
      selectedItemColor: primary,
      unselectedItemColor: textSecondary,
      elevation: 12,
      type: BottomNavigationBarType.fixed,
      selectedLabelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      unselectedLabelStyle: TextStyle(fontSize: 11),
    ),

  
    chipTheme: ChipThemeData(
      backgroundColor: primary.withOpacity(0.08),
      selectedColor: primary.withOpacity(0.18),
      labelStyle: const TextStyle(
        color: primary,
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    ),
  );
}


class AppConstants {
  static const String googleApiKey = 'AIzaSyCyA4mtUOoeIp47Aek2wETu9PXLl6iMjnU';

  // Varsayılan arama yarıçapı (metre)
  static const int defaultRadius = 5000;
  static const int minRadius = 500;
  static const int maxRadius = 50000;

  // gezi kategorileri 
  static const List<PlaceCategory> categories = [
    PlaceCategory(id: 'tourist_attraction', label: 'Turistik', icon: '🏛️'),
    PlaceCategory(id: 'museum', label: 'Müze', icon: '🖼️'),
    PlaceCategory(id: 'church', label: 'Dini Yapı', icon: '⛪'),
    PlaceCategory(id: 'mosque', label: 'Cami', icon: '🕌'),
    PlaceCategory(id: 'park', label: 'Park', icon: '🌳'),
    PlaceCategory(id: 'natural_feature', label: 'Doğa', icon: '🏞️'),
    PlaceCategory(id: 'art_gallery', label: 'Galeri', icon: '🎨'),
    PlaceCategory(id: 'zoo', label: 'Hayvanat', icon: '🦁'),
    PlaceCategory(id: 'amusement_park', label: 'Eğlence', icon: '🎡'),
    PlaceCategory(id: 'aquarium', label: 'Akvaryum', icon: '🐠'),
  ];
}

class PlaceCategory {
  final String id;
  final String label;
  final String icon;
  const PlaceCategory({
    required this.id,
    required this.label,
    required this.icon,
  });
}
