import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/colors.dart';

import '../widgets/tracker_card.dart';
import 'weight_tracker_screen.dart';

class TrackersScreen extends StatelessWidget {
  const TrackersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 100),
        physics: const BouncingScrollPhysics(),
        children: [
          Text(
            "Trackers",
            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
              fontWeight: FontWeight.bold,
              fontFamily: GoogleFonts.poppins().fontFamily,
            ),
          ).animate().fadeIn().slideX(),
          const SizedBox(height: 8),
          Text(
            "Keep track of your health goals",
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(
                context,
              ).textTheme.bodyMedium?.color?.withOpacity(0.7),
              fontFamily: GoogleFonts.inter().fontFamily,
            ),
          ).animate().fadeIn().slideX(delay: 100.ms),
          const SizedBox(height: 32),

          LayoutBuilder(
            builder: (context, constraints) {
              final crossAxisCount = constraints.maxWidth > 600 ? 4 : 2;
              return GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: crossAxisCount,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 0.85,
                children: [
                  TrackerCard(
                    title: "Hydration",
                    value: "1.2",
                    unit: "L",
                    color: AppColors.hydration,
                    icon: Icons.water_drop_rounded,
                    onTap: () {},
                  ),
                  TrackerCard(
                    title: "Medication",
                    value: "2",
                    unit: "Left",
                    color: AppColors.medication,
                    icon: Icons.medication_rounded,
                    onTap: () {},
                  ),
                  TrackerCard(
                    title: "Cycle",
                    value: "12",
                    unit: "Day",
                    color: AppColors.cycle,
                    icon: Icons.calendar_month_rounded,
                    onTap: () {},
                  ),
                  TrackerCard(
                    title: "Weight",
                    value: "65",
                    unit: "kg",
                    color: AppColors.weight,
                    icon: Icons.monitor_weight_rounded,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const WeightTrackerScreen(),
                        ),
                      );
                    },
                  ),
                  TrackerCard(
                    title: "Calories",
                    value: "1,200",
                    unit: "kcal",
                    color: AppColors.calories,
                    icon: Icons.local_fire_department_rounded,
                    onTap: () {},
                  ),
                ],
              );
            },
          ).animate().fadeIn().scale(delay: 200.ms),
        ],
      ),
    );
  }
}
