import 'package:flutter/material.dart';

class AppColors {
  // Brand Colors
  static const Color primary = Color(0xFFE94A00); // Vibrant Orange
  
  // Secondary Colors (Extracted from Figma tags)
  static const Color lavender = Color(0xFFD0D2FF);
  static const Color periwinkle = Color(0xFFB2B4FF);
  static const Color rose = Color(0xFFFFD2D2);
  static const Color peach = Color(0xFFFFB4B4);
  static const Color yellow = Color(0xFFFFC107); // Secondary Yellow/Gold
  
  // Neutral Colors
  static const Color white = Color(0xFFFFFFFF);
  static const Color white80 = Color(0xCCFFFFFF); // 80% opacity
  static const Color background = Color(0xFFFFFFFF); // Pure white as per frame
  static const Color black = Color(0xFF000000);
  static const Color black40 = Color(0x66000000); // 40% opacity for overlays
  static const Color darkGrey = Color(0xFF1A1A1A);
  static const Color mediumGrey = Color(0xFF666666);
  static const Color grey = mediumGrey;
  static const Color lightGrey = Color(0xFF999999);
  static const Color divider = Color(0xFFEEEEEE);

  // Splash Gradient
  static const List<Color> splashGradient = [
    Color(0xFFFFFFFF),
    Color(0xFFE94A00),
  ];

  // Auth Overlay
  static const Color authOverlay = Color(0x33000000); // 20% black overlay
  
  // Feedback Colors
  static const Color success = Color(0xFF4CAF50);
  static const Color error = Color(0xFFF44336);
  static const Color warning = Color(0xFFFF9800);
}
