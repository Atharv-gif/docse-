import 'package:flutter/material.dart';

class AppColors {
  // Backgrounds
  static const Color backgroundLight = Colors.white;
  static const Color backgroundDark = Color(0xFF1E1E1E);

  static const Color cardLight = Color(0xFFF5F5F5);
  static const Color cardDark = Color(0xFF2C2C2C);

  static const Color background = Color(
    0xFFF5F7FA,
  ); // Keeping for legacy reference if needed, or replace usage
  static const Color cardBackground = Colors.white;

  // Nav Bar
  static const Color navBarLight = Color(0xFFF0F0F0); // Slightly greyish
  static const Color navBarDark = Color(0xFF2C2C2C); // Matches cardDark
  static const Color navBarIconActive = Color(0xFF6C63FF); // Vibrant Purple
  static const Color navBarIconInactive = Color(0xFF8E8E93);

  // Feature Cards (Dark Mode)
  static const Color symptomAnalysis = Color(0xFF6C63FF); // Vibrant Purple
  static const Color healthChat = Color(0xFFFF6584); // Vibrant Pink

  static const Color diet = Color(0xFF4ECDC4); // Vibrant Teal
  static const Color tips = Color(0xFFFFD93D); // Vibrant Yellow
  static const Color exercise = Color(0xFFFF8C42); // Vibrant Orange

  // Feature Cards (Light Mode - More Saturated)
  static const Color dietLight = Color(0xFF00897B); // Deep Teal
  static const Color tipsLight = Color(0xFFFFA000); // Deep Amber
  static const Color exerciseLight = Color(0xFFE65100); // Deep Orange

  // Trackers (Dark Mode)
  static const Color hydration = Color(0xFF4FACFE); // Bright Blue
  static const Color medication = Color(0xFFA18CD1); // Soft Purple
  static const Color cycle = Color(0xFFFF9A9E); // Soft Pink
  static const Color weight = Color(0xFF84FAB0); // Mint Green
  static const Color calories = Color(0xFFFDA085); // Peach

  // Trackers (Light Mode - More Saturated)
  static const Color hydrationLight = Color(0xFF1E88E5); // Deep Blue
  static const Color medicationLight = Color(0xFF7E57C2); // Deep Purple
  static const Color cycleLight = Color(0xFFE91E63); // Deep Pink
  static const Color cyclePeriod = Color(0xFFFF5252); // Red for period
  static const Color cycleOvulation = Color(0xFF448AFF); // Blue for ovulation
  static const Color cycleFertile = Color(0xFF82B1FF); // Light blue for fertile
  static const Color caloriesLight = Color(0xFFFF6F00); // Deep Orange

  // Text
  static const Color textPrimary = Color(0xFF2D3436);
  static const Color textSecondary = Color(0xFF636E72);
  static const Color textWhite = Colors.white;
}
