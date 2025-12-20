import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/colors.dart';

import '../widgets/tracker_card.dart';
import '../widgets/water_glass_widget.dart';
import 'weight_tracker_screen.dart';
import 'hydration_tracker_screen.dart';

import 'package:fl_chart/fl_chart.dart';
import '../services/database_helper.dart';
import '../services/hydration_repository.dart';
import '../services/cycle_repository.dart';
import 'medication_tracker_screen.dart';
import 'menstrual_tracker_screen.dart';
import '../services/medication_repository.dart';

class TrackersScreen extends StatefulWidget {
  const TrackersScreen({super.key});

  @override
  State<TrackersScreen> createState() => _TrackersScreenState();
}

class _TrackersScreenState extends State<TrackersScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final HydrationRepository _hydrationRepo = HydrationRepository();
  final CycleRepository _cycleRepo = CycleRepository();
  final MedicationRepository _medicationRepo = MedicationRepository();

  List<Map<String, dynamic>> _weightHistory = [];
  double? _currentWeight;
  double? _targetWeight;

  int _todayHydration = 0;
  int _hydrationGoal = 2000;

  int _medicationCount = 0;

  String _cycleStatusValue = "--";
  String _cycleStatusUnit = "--";

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final weights = await _dbHelper.getWeights();
    final target = await _dbHelper.getTargetWeight();

    final today = DateTime.now();
    final hydration = await _hydrationRepo.getIntake(today);
    final goal = await _hydrationRepo.getGoal();

    final meds = await _medicationRepo.getMedications();

    // Load Cycle Data
    String cycleVal = "--";
    String cycleUnit = "--";

    final activeCycle = await _cycleRepo.getCurrentCycle();
    if (activeCycle != null) {
      final start = DateTime.parse(activeCycle['start_date']);
      final day = DateTime.now().difference(start).inDays + 1;
      cycleVal = "$day";
      cycleUnit = "Day of Period";
    } else {
      final lastCycle = await _cycleRepo.getLastCycle();
      if (lastCycle != null) {
        final start = DateTime.parse(lastCycle['start_date']);
        final day = DateTime.now().difference(start).inDays + 1;
        cycleVal = "$day";
        cycleUnit = "Day of Cycle";
      } else {
        cycleVal = "Start";
        cycleUnit = "Tracking";
      }
    }

    if (mounted) {
      setState(() {
        _weightHistory = weights;
        if (weights.isNotEmpty) {
          _currentWeight = weights.last['weight'] as double;
        }
        _targetWeight = target;
        _todayHydration = hydration;
        _hydrationGoal = goal;
        _medicationCount = meds.length;
        _cycleStatusValue = cycleVal;
        _cycleStatusUnit = cycleUnit;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Reload data when screen comes into focus

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 120),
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
                    value: (_todayHydration / 1000).toStringAsFixed(1),
                    unit: "L",
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.hydration
                        : AppColors.hydrationLight,
                    icon: Icons.water_drop_rounded,
                    chart: _todayHydration > 0
                        ? Center(
                            child: WaterGlassWidget(
                              percentage: (_todayHydration / _hydrationGoal)
                                  .clamp(0.0, 1.0),
                              color:
                                  Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? AppColors.hydration
                                  : AppColors.hydrationLight,
                            ),
                          )
                        : null,
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const HydrationTrackerScreen(),
                        ),
                      );
                      _loadData();
                    },
                  ),
                  TrackerCard(
                    title: "Medication",
                    value: "$_medicationCount",
                    unit: "Active",
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.medication
                        : AppColors.medicationLight,
                    icon: Icons.medication_rounded,
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const MedicationTrackerScreen(),
                        ),
                      );
                      _loadData();
                    },
                  ),
                  TrackerCard(
                    title: "Cycle",
                    value: _cycleStatusValue,
                    unit: _cycleStatusUnit,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.cycle
                        : AppColors.cycleLight,
                    icon: Icons.calendar_month_rounded,
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const MenstrualTrackerScreen(),
                        ),
                      );
                      _loadData();
                    },
                  ),
                  TrackerCard(
                    title: "Weight",
                    value: _currentWeight?.toStringAsFixed(1) ?? "65",
                    unit: "kg",
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors
                              .weight // Mint green for dark theme
                        : const Color(
                            0xFF2D9F5D,
                          ), // Darker green for light theme
                    icon: Icons.monitor_weight_rounded,
                    chart: _weightHistory.length > 1 ? _buildMiniChart() : null,
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const WeightTrackerScreen(),
                        ),
                      );
                      _loadData(); // Refresh data on return
                    },
                  ),
                  TrackerCard(
                    title: "Calories",
                    value: "1,200",
                    unit: "kcal",
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.calories
                        : AppColors.caloriesLight,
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

  Widget _buildMiniChart() {
    // Filter last 30 days for mini chart
    final now = DateTime.now();
    final cutoff = now.subtract(const Duration(days: 30));
    final filteredData = _weightHistory.where((entry) {
      final date = DateTime.parse(entry['date'] as String);
      return date.isAfter(cutoff);
    }).toList();

    if (filteredData.isEmpty) return const SizedBox.shrink();

    final spots = filteredData.map((e) {
      final date = DateTime.parse(e['date'] as String);
      return FlSpot(
        date.millisecondsSinceEpoch.toDouble(),
        e['weight'] as double,
      );
    }).toList();

    double minWeight = filteredData
        .map((e) => e['weight'] as double)
        .reduce((a, b) => a < b ? a : b);
    double maxWeight = filteredData
        .map((e) => e['weight'] as double)
        .reduce((a, b) => a > b ? a : b);

    // Adjust min/max to include target weight if it exists
    if (_targetWeight != null) {
      minWeight = minWeight < _targetWeight! ? minWeight : _targetWeight!;
      maxWeight = maxWeight > _targetWeight! ? maxWeight : _targetWeight!;
    }

    final chartColor = Theme.of(context).brightness == Brightness.dark
        ? AppColors
              .weight // Mint green for dark theme
        : const Color(0xFF2D9F5D); // Darker green for light theme

    return LineChart(
      LineChartData(
        minY: minWeight - 30,
        maxY: maxWeight + 30,
        gridData: FlGridData(show: false),
        titlesData: FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        lineTouchData: LineTouchData(enabled: false),
        extraLinesData: _targetWeight != null
            ? ExtraLinesData(
                horizontalLines: [
                  HorizontalLine(
                    y: _targetWeight!,
                    color: Colors.red,
                    strokeWidth: 1.5,
                    dashArray: [4, 4],
                  ),
                ],
              )
            : null,
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: chartColor,
            barWidth: 2,
            isStrokeCapRound: true,
            dotData: FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: chartColor.withOpacity(0.2),
            ),
          ),
        ],
      ),
    );
  }
}
