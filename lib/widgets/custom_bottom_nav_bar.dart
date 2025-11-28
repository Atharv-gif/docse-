import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/colors.dart';

class CustomBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const CustomBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final inactiveIconColor = isDark ? Colors.white60 : Colors.black38;

    return Padding(
      padding: const EdgeInsets.only(bottom: 24, left: 24, right: 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(35),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            height: 70,
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.navBarDark.withOpacity(0.7)
                  : AppColors.navBarLight.withOpacity(0.8),
              borderRadius: BorderRadius.circular(35),
              border: Border.all(
                color: isDark
                    ? Colors.white.withOpacity(0.1)
                    : Colors.white.withOpacity(0.5),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildNavItem(
                  0,
                  Icons.home_rounded,
                  'Home',
                  isDark,
                  inactiveIconColor,
                ),
                _buildNavItem(
                  1,
                  Icons.access_time_filled_rounded,
                  'Trackers',
                  isDark,
                  inactiveIconColor,
                ),
                _buildNavItem(
                  2,
                  Icons.person_rounded,
                  'Profile',
                  isDark,
                  inactiveIconColor,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    int index,
    IconData icon,
    String label,
    bool isDark,
    Color inactiveColor,
  ) {
    final isSelected = currentIndex == index;
    final activeColor = isDark
        ? AppColors.navBarIconActive
        : AppColors.navBarIconActive;

    return GestureDetector(
      onTap: () => onTap(index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark
                    ? Colors.black.withOpacity(0.1)
                    : Colors.white.withOpacity(0.1))
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: AnimatedScale(
          scale: isSelected ? 1.1 : 1.0,
          duration: const Duration(milliseconds: 200),
          child: Icon(
            icon,
            color: isSelected ? activeColor : inactiveColor,
            size: 28,
          ),
        ).animate(target: isSelected ? 1 : 0).shimmer(duration: 1000.ms),
      ),
    );
  }
}
