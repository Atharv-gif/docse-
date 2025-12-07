import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/cycle_repository.dart';
import '../services/menstrual_calculator.dart';
import '../theme/colors.dart';

class MenstrualTrackerScreen extends StatefulWidget {
  const MenstrualTrackerScreen({super.key});

  @override
  State<MenstrualTrackerScreen> createState() => _MenstrualTrackerScreenState();
}

class _MenstrualTrackerScreenState extends State<MenstrualTrackerScreen> {
  final CycleRepository _repository = CycleRepository();

  bool _isLoading = true;
  Map<String, dynamic>? _activeCycle;
  List<Map<String, dynamic>> _pastCycles = [];
  int _cycleLength = MenstrualCycleCalculator.defaultObservedCycleLength;
  int _bleedingLength = MenstrualCycleCalculator.defaultPeriodLength;

  DateTime _focusedDay = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    final currentCycle = await _repository.getCurrentCycle();
    final allCycles = await _repository.getCycles();
    final cycleLen = await _repository.getCalculatedCycleLength();
    final bleedingLen = await _repository.getBleedingLength();

    // Filter standard cycles
    final past = allCycles.where((c) => c['end_date'] != null).toList();

    if (mounted) {
      setState(() {
        _activeCycle = currentCycle;
        _pastCycles = past;
        _cycleLength = cycleLen;
        _bleedingLength = bleedingLen;
        _isLoading = false;
      });
    }
  }

  Future<void> _togglePeriod() async {
    if (_activeCycle == null) {
      // Start Period
      await _repository.addCycle(DateTime.now(), null);
    } else {
      // End Period
      await _repository.endCycle(_activeCycle!['id'] as int, DateTime.now());
    }
    await _loadData();
  }

  Map<DateTime, List<String>> _getEvents(DateTime startDate) {
    // Generate events for the visible month
    // Events: Period, Ovulation, Fertile
    // We need to look at:
    // 1. Past recorded cycles (Period days)
    // 2. Predictions based on last cycle (if we have one)

    final events = <DateTime, List<String>>{};

    // 1. Past Cycles
    // Merge active cycle into a list of "all relevant cycles" for display
    final cyclesToProcess = [..._pastCycles];
    if (_activeCycle != null) {
      cyclesToProcess.insert(0, _activeCycle!);
    }

    for (var cycle in cyclesToProcess) {
      final start = DateTime.parse(cycle['start_date'] as String);
      // Normalize to date only
      final startDay = DateTime(start.year, start.month, start.day);

      DateTime endDay;
      if (cycle['end_date'] != null) {
        final end = DateTime.parse(cycle['end_date'] as String);
        endDay = DateTime(end.year, end.month, end.day);
      } else {
        // If active, assume today is the end for display purposes (or just mark up to today)
        final now = DateTime.now();
        endDay = DateTime(now.year, now.month, now.day);
      }

      // Mark period days
      var d = startDay;
      while (!d.isAfter(endDay)) {
        events[d] = ['period'];
        d = d.add(const Duration(days: 1));
      }
    }

    // 2. Predictions (Future)
    // Based on the LATEST cycle start
    if (cyclesToProcess.isNotEmpty) {
      final lastStartStr = cyclesToProcess.first['start_date'] as String;
      final lastStart = DateTime.parse(lastStartStr);

      // Calculate next 3 months of predictions
      for (int i = 0; i < 3; i++) {
        final predictedStart = lastStart.add(
          Duration(days: _cycleLength * (i + 1)),
        );
        // Predicted Period
        final pPeriod = MenstrualCycleCalculator.calculatePredictedPeriod(
          lastStart.add(Duration(days: _cycleLength * i)),
          _cycleLength,
          _bleedingLength,
        );

        for (var date in pPeriod) {
          final d = DateTime(date.year, date.month, date.day);
          // distinct from recorded period
          if (!events.containsKey(d)) {
            events[d] = ['predicted_period'];
          }
        }

        // Predicted Ovulation
        final ovulation = MenstrualCycleCalculator.calculateOvulation(
          lastStart.add(Duration(days: _cycleLength * i)),
          _cycleLength,
        );
        final od = DateTime(ovulation.year, ovulation.month, ovulation.day);
        if (!events.containsKey(od)) {
          // Don't overwrite if overlap? Actually ovulation usually distinct
          events[od] = ['ovulation'];
        }

        // Predicted Fertile
        final fertile = MenstrualCycleCalculator.calculateFertileWindow(
          ovulation,
        );
        for (var date in fertile) {
          final fd = DateTime(date.year, date.month, date.day);
          if (!events.containsKey(fd)) {
            events[fd] = ['fertile'];
          } else if (events[fd]!.contains('period')) {
            // rare overlap?
          } else if (events[fd]!.contains('ovulation')) {
            // keep ovulation as primary label
          }
        }
      }
    }

    return events;
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // Using defined colors
    final primaryColor = isDark ? AppColors.cycle : AppColors.cycleLight;

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDark
          : AppColors.backgroundLight,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : CustomScrollView(
              slivers: [
                SliverAppBar(
                  leading: IconButton(
                    icon: Icon(
                      Icons.arrow_back,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  backgroundColor: isDark
                      ? AppColors.backgroundDark
                      : AppColors.backgroundLight,
                  elevation: 0,
                  expandedHeight: 0,
                  floating: true,
                  title: Text(
                    "Cycle Tracker",
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontFamily: GoogleFonts.poppins().fontFamily,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                ),

                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24.0,
                      vertical: 0,
                    ),
                    child: Column(
                      children: [
                        _buildCycleStatusCard(context, isDark, primaryColor),
                        const SizedBox(height: 24),
                        _buildCalendar(context, isDark),
                        const SizedBox(height: 32),
                        _buildLegend(context, isDark),
                        const SizedBox(height: 40),
                        _buildActionButton(context, primaryColor),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildCycleStatusCard(BuildContext context, bool isDark, Color color) {
    String statusTitle = "No Data";
    String statusSubtitle = "Log your period to start tracking";

    if (_activeCycle != null) {
      final start = DateTime.parse(_activeCycle!['start_date']);
      final days = DateTime.now().difference(start).inDays + 1;
      statusTitle = "Period: Day $days";
      statusSubtitle = "High chance of low energy";
    } else if (_pastCycles.isNotEmpty) {
      final lastStart = DateTime.parse(_pastCycles.first['start_date']);
      final nextPeriod = MenstrualCycleCalculator.calculateNextPeriodStart(
        lastStart,
        _cycleLength,
      );
      final daysUntil = nextPeriod.difference(DateTime.now()).inDays;

      // Calculate current cycle day
      final cycleDay = DateTime.now().difference(lastStart).inDays + 1;

      if (cycleDay == _cycleLength - 14) {
        // Roughly ovulation
        statusTitle = "Ovulation Day";
        statusSubtitle = "High chance of fertility";
      } else {
        if (daysUntil > 0) {
          statusTitle = "$daysUntil Days";
          statusSubtitle = "until next period";
        } else if (daysUntil == 0) {
          statusTitle = "Period Expected";
          statusSubtitle = "Today";
        } else {
          statusTitle = "${daysUntil.abs()} Days Late";
          statusSubtitle = "Update your log if it started";
        }
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(0.8), color],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            statusTitle,
            style: GoogleFonts.poppins(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            statusSubtitle,
            style: GoogleFonts.inter(
              fontSize: 16,
              color: Colors.white.withOpacity(0.9),
            ),
          ),
        ],
      ),
    ).animate().fadeIn().scale();
  }

  Widget _buildCalendar(BuildContext context, bool isDark) {
    // Simple custom calendar implementation
    // We will show current month
    final monthStart = DateTime(_focusedDay.year, _focusedDay.month, 1);
    final daysInMonth = DateUtils.getDaysInMonth(
      _focusedDay.year,
      _focusedDay.month,
    );
    final monthEnd = DateTime(_focusedDay.year, _focusedDay.month, daysInMonth);

    final firstWeekday = monthStart.weekday; // 1 = Mon, 7 = Sun

    // Events Map
    final events = _getEvents(monthStart);

    return Column(
      children: [
        // Header (Month Navigation)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: () => setState(() {
                _focusedDay = DateTime(_focusedDay.year, _focusedDay.month - 1);
              }),
            ),
            Text(
              DateFormat('MMMM yyyy').format(_focusedDay),
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: () => setState(() {
                _focusedDay = DateTime(_focusedDay.year, _focusedDay.month + 1);
              }),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Weekdays
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: ["M", "T", "W", "T", "F", "S", "S"]
              .map(
                (d) => Text(
                  d,
                  style: TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 8),

        // Days Grid
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: daysInMonth + (firstWeekday - 1),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          itemBuilder: (context, index) {
            if (index < firstWeekday - 1) {
              return const SizedBox.shrink();
            }
            final dayNum = index - (firstWeekday - 1) + 1;
            final date = DateTime(_focusedDay.year, _focusedDay.month, dayNum);

            // Determine style based on event
            Color? bgColor;
            Color? borderColor;
            Color textColor = isDark ? Colors.white : Colors.black;
            bool isToday = _isSameDay(date, DateTime.now());

            final dayEvents = events[date] ?? [];

            if (dayEvents.contains('period')) {
              bgColor = AppColors.cyclePeriod;
              textColor = Colors.white;
            } else if (dayEvents.contains('predicted_period')) {
              bgColor = AppColors.cyclePeriod.withOpacity(0.3);
              borderColor = AppColors.cyclePeriod;
            } else if (dayEvents.contains('ovulation')) {
              bgColor = AppColors.cycleOvulation;
              textColor = Colors.white;
            } else if (dayEvents.contains('fertile')) {
              bgColor = AppColors.cycleFertile.withOpacity(0.5); // lighter
            }

            if (isToday) {
              borderColor = Theme.of(context).primaryColor;
            }

            return Container(
              decoration: BoxDecoration(
                color: bgColor,
                shape: BoxShape.circle,
                border: borderColor != null
                    ? Border.all(color: borderColor, width: 2)
                    : null,
              ),
              alignment: Alignment.center,
              child: Text(
                "$dayNum",
                style: TextStyle(
                  color: textColor,
                  fontWeight: isToday || bgColor != null
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildLegend(BuildContext context, bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _legendItem(AppColors.cyclePeriod, "Period"),
        _legendItem(AppColors.cycleFertile, "Fertile"),
        _legendItem(AppColors.cycleOvulation, "Ovulation"),
      ],
    );
  }

  Widget _legendItem(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  Widget _buildActionButton(BuildContext context, Color color) {
    final isBleeding = _activeCycle != null;

    return SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton.icon(
        onPressed: _togglePeriod,
        style: FilledButton.styleFrom(
          backgroundColor: isBleeding
              ? Colors.grey[800]
              : AppColors.cyclePeriod,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        icon: Icon(isBleeding ? Icons.stop_circle_outlined : Icons.water_drop),
        label: Text(
          isBleeding ? "End Period" : "Log Period Start",
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
