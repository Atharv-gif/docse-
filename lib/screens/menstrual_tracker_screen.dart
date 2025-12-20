import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../services/cycle_repository.dart';
import '../services/menstrual_calculator.dart';
import '../theme/colors.dart';
import '../widgets/animated_gradient_background.dart';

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
    final events = <DateTime, List<String>>{};

    // 1. Past Cycles
    final cyclesToProcess = [..._pastCycles];
    if (_activeCycle != null) {
      cyclesToProcess.insert(0, _activeCycle!);
    }

    for (var cycle in cyclesToProcess) {
      final start = DateTime.parse(cycle['start_date'] as String);
      final startDay = DateTime(start.year, start.month, start.day);

      DateTime endDay;
      if (cycle['end_date'] != null) {
        final end = DateTime.parse(cycle['end_date'] as String);
        endDay = DateTime(end.year, end.month, end.day);
      } else {
        final now = DateTime.now();
        endDay = DateTime(now.year, now.month, now.day);
      }

      var d = startDay;
      while (!d.isAfter(endDay)) {
        events[d] = ['period'];
        d = d.add(const Duration(days: 1));
      }
    }

    // 2. Predictions (Future)
    if (cyclesToProcess.isNotEmpty) {
      final lastStartStr = cyclesToProcess.first['start_date'] as String;
      final lastStart = DateTime.parse(lastStartStr);

      for (int i = 0; i < 3; i++) {
        // Predicted Period
        final pPeriod = MenstrualCycleCalculator.calculatePredictedPeriod(
          lastStart.add(Duration(days: _cycleLength * i)),
          _cycleLength,
          _bleedingLength,
        );

        for (var date in pPeriod) {
          final d = DateTime(date.year, date.month, date.day);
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
          events[od] = ['ovulation'];
        }

        // Predicted Fertile
        // Try irregular method first (requires 3+ cycles in last 6 months)
        final predictedCycleStart = lastStart.add(
          Duration(days: _cycleLength * i),
        );
        List<DateTime> fertile =
            MenstrualCycleCalculator.calculateFertileWindowIrregular(
              predictedCycleStart,
              _pastCycles,
            );

        // Fallback to standard if irregular method returns empty (not enough data)
        if (fertile.isEmpty) {
          fertile = MenstrualCycleCalculator.calculateFertileWindow(ovulation);
        }

        for (var date in fertile) {
          final fd = DateTime(date.year, date.month, date.day);
          if (!events.containsKey(fd)) {
            events[fd] = ['fertile'];
          } else if (events[fd]!.contains('period')) {
            // rare overlap
          } else if (events[fd]!.contains('ovulation')) {
            // keep ovulation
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

    return Scaffold(
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                // Hero Image
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 350,
                  child: Image.network(
                    'https://images.unsplash.com/vector-1755289088417-5ff897adf5a8?fm=jpg&q=60&w=3000&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D', // Abstract Red Gradient
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: AppColors.cycle.withOpacity(0.3),
                        child: const Center(
                          child: Icon(
                            Icons.image_not_supported_outlined,
                            color: Colors.white54,
                            size: 48,
                          ),
                        ),
                      );
                    },
                  ),
                ),

                Positioned.fill(
                  child: CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      const SliverToBoxAdapter(child: SizedBox(height: 280)),
                      SliverToBoxAdapter(
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(32),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 10,
                                offset: const Offset(0, -5),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(32),
                            ),
                            child: AnimatedGradientBackground(
                              isDarkTheme: isDark,
                              child: Padding(
                                padding: const EdgeInsets.all(24.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Center(
                                      child: Container(
                                        width: 40,
                                        height: 4,
                                        decoration: BoxDecoration(
                                          color: Colors.grey.withOpacity(0.3),
                                          borderRadius: BorderRadius.circular(
                                            2,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 24),

                                    // Header & Action Button
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          "Cycle Tracker",
                                          style: Theme.of(context)
                                              .textTheme
                                              .headlineMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.bold,
                                                fontFamily:
                                                    GoogleFonts.poppins()
                                                        .fontFamily,
                                              ),
                                        ),
                                        _buildActionButton(context),
                                      ],
                                    ),
                                    const SizedBox(height: 32),

                                    _buildGlassContainer(
                                      context,
                                      child: _buildCycleStatusContent(
                                        context,
                                        isDark,
                                      ),
                                    ),
                                    const SizedBox(height: 24),

                                    // Calendar
                                    _buildGlassContainer(
                                      context,
                                      child: Column(
                                        children: [
                                          _buildCalendar(context, isDark),
                                          const SizedBox(height: 16),
                                          const Divider(),
                                          const SizedBox(height: 16),
                                          _buildLegend(context, isDark),
                                        ],
                                      ),
                                    ),

                                    const SizedBox(height: 24),

                                    // Phase Info Card
                                    if (_activeCycle != null ||
                                        _pastCycles.isNotEmpty)
                                      _buildGlassContainer(
                                        context,
                                        child: _buildPhaseInfo(context, isDark),
                                      ),
                                    const SizedBox(height: 100),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Back Button
                Positioned(
                  top: MediaQuery.of(context).padding.top + 10,
                  left: 16,
                  child: CircleAvatar(
                    backgroundColor: Colors.black26,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildGlassContainer(BuildContext context, {required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white.withOpacity(0.05)
                : Colors.white.withOpacity(0.4),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withOpacity(0.2)),
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _buildActionButton(BuildContext context) {
    final isBleeding = _activeCycle != null;

    // State 1 (Not Bleeding): Ready to Start. Value=False. BG=Blue, Icon=White.
    // State 2 (Bleeding): Ready to End. Value=True. BG=Red, Icon=White.

    // User request: "remain white on a blue background when not bleeding" -> Icon White, BG Blue.
    // "turn red when bleeding" -> BG Red.

    final bgColor = isBleeding
        ? AppColors.cyclePeriod
        : AppColors.cycleOvulation;
    final iconColor = Colors.white;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () async {
          // Determine message before toggling (based on current state)
          final msg = isBleeding ? "Period ended" : "Period started";

          await _togglePeriod();

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(msg),
                duration: const Duration(seconds: 2),
                backgroundColor: AppColors.cyclePeriod,
              ),
            );
          }
        },
        borderRadius: BorderRadius.circular(30),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: bgColor.withOpacity(0.4),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.water_drop_rounded, color: iconColor, size: 20),
              const SizedBox(width: 8),
              Text(
                isBleeding ? "End Period" : "Log Period",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhaseInfo(BuildContext context, bool isDark) {
    int dayInCycle = 1;
    if (_activeCycle != null) {
      final start = DateTime.parse(_activeCycle!['start_date']);
      dayInCycle = DateTime.now().difference(start).inDays + 1;
    } else if (_pastCycles.isNotEmpty) {
      final start = DateTime.parse(_pastCycles.first['start_date']);
      dayInCycle = DateTime.now().difference(start).inDays + 1;
    }

    final phase = MenstrualCycleCalculator.getPhase(
      dayInCycle,
      _cycleLength,
      _bleedingLength,
    );

    if (phase == MenstrualPhase.unknown) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.health_and_safety_rounded,
              color: Color(phase.colorHex),
              size: 24,
            ),
            const SizedBox(width: 8),
            Text(
              phase.name,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Color(phase.colorHex),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(phase.description, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Color(phase.colorHex).withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Color(phase.colorHex).withOpacity(0.3)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.lightbulb_outline_rounded,
                size: 20,
                color: Color(phase.colorHex),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  phase.recommendation,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: isDark ? Colors.grey[300] : Colors.grey[800],
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCycleStatusContent(BuildContext context, bool isDark) {
    String statusTitle = "No Data";
    String statusSubtitle = "Log your period to start status";
    IconData icon = Icons.calendar_today;
    Color color = Colors.grey;

    if (_activeCycle != null) {
      final start = DateTime.parse(_activeCycle!['start_date']);
      final days = DateTime.now().difference(start).inDays + 1;
      statusTitle = "Period: Day $days";
      statusSubtitle = "Flow intensity tracking coming soon";
      icon = Icons.water_drop;
      color = AppColors.cyclePeriod;
    } else if (_pastCycles.isNotEmpty) {
      final lastStart = DateTime.parse(_pastCycles.first['start_date']);
      final nextPeriod = MenstrualCycleCalculator.calculateNextPeriodStart(
        lastStart,
        _cycleLength,
      );
      final daysUntil = nextPeriod.difference(DateTime.now()).inDays;
      final cycleDay = DateTime.now().difference(lastStart).inDays + 1;

      if (cycleDay >= _cycleLength - 15 && cycleDay <= _cycleLength - 13) {
        statusTitle = "Ovulation Window";
        statusSubtitle = "High fertility chance";
        icon = Icons.egg_alt;
        color = AppColors.cycleOvulation;
      } else {
        if (daysUntil > 0) {
          statusTitle = "$daysUntil Days";
          statusSubtitle = "Until next period";
          icon = Icons.hourglass_empty;
          color = isDark ? Colors.white70 : Colors.black87;
        } else if (daysUntil == 0) {
          statusTitle = "Period Expected";
          statusSubtitle = "Today";
          icon = Icons.priority_high;
          color = AppColors.cyclePeriod;
        } else {
          statusTitle = "${daysUntil.abs()} Days Late";
          statusSubtitle = "Update if started";
          icon = Icons.warning_amber;
          color = Colors.orange;
        }
      }
    }

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 32),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                statusTitle,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                statusSubtitle,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: isDark ? Colors.white60 : Colors.black54,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCalendar(BuildContext context, bool isDark) {
    final monthStart = DateTime(_focusedDay.year, _focusedDay.month, 1);
    final daysInMonth = DateUtils.getDaysInMonth(
      _focusedDay.year,
      _focusedDay.month,
    );

    final firstWeekday = monthStart.weekday;

    final events = _getEvents(monthStart);

    return Column(
      children: [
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
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: ["M", "T", "W", "T", "F", "S", "S"]
              .map(
                (d) => Text(
                  d,
                  style: TextStyle(
                    color: isDark ? Colors.white54 : Colors.black54,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 8),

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
              bgColor = AppColors.cycleFertile.withOpacity(0.5);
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
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
