class MenstrualCycleCalculator {
  static const int defaultObservedCycleLength = 28;
  static const int defaultPeriodLength = 5;
  static const int lutealPhaseLength = 14;

  /// Calculates the estimated ovulation date based on cycle start date and cycle length.
  /// Standard calculation assumes ovulation occurs 14 days before the *next* period start.
  /// So: Ovulation = CycleStart + CycleLength - 14.
  static DateTime calculateOvulation(DateTime cycleStart, int cycleLength) {
    return cycleStart.add(Duration(days: cycleLength - lutealPhaseLength));
  }

  /// Calculates the predicted start date of the next period.
  static DateTime calculateNextPeriodStart(
    DateTime cycleStart,
    int cycleLength,
  ) {
    return cycleStart.add(Duration(days: cycleLength));
  }

  /// Calculates the predicted period days (bleeding days).
  static List<DateTime> calculatePredictedPeriod(
    DateTime cycleStart,
    int cycleLength,
    int bleedingLength,
  ) {
    final nextPeriodStart = calculateNextPeriodStart(cycleStart, cycleLength);
    return List.generate(bleedingLength, (index) {
      return nextPeriodStart.add(Duration(days: index));
    });
  }

  /// Calculates the fertile window (typically 5 days ending on ovulation day).
  /// Standard Method: 5-6 days.
  /// 5 days before ovulation + ovulation day
  static List<DateTime> calculateFertileWindow(DateTime ovulationDate) {
    return List.generate(6, (index) {
      // index 0 -> ovulation - 5 days
      // index 5 -> ovulation
      return ovulationDate.subtract(Duration(days: 5 - index));
    });
  }

  /// Irregular Cycles Method for Fertile Window.
  /// Uses the shortest and longest cycles over 6 months:
  /// Start Day = Shortest Cycle Length - 18
  /// End Day = Longest Cycle Length - 11
  /// Returns a list of DateTimes relative to the *current* cycle start.
  static List<DateTime> calculateFertileWindowIrregular(
    DateTime currentCycleStart,
    List<Map<String, dynamic>> pastCycles,
  ) {
    if (pastCycles.isEmpty) return [];

    // Filter cycles from the last 6 months
    final sixMonthsAgo = DateTime.now().subtract(const Duration(days: 180));
    final recentCycles = pastCycles.where((c) {
      return DateTime.parse(c['start_date']).isAfter(sixMonthsAgo);
    }).toList();

    if (recentCycles.length < 3) {
      // Not enough data for irregular method, return empty to fallback to standard
      return [];
    }

    // Need to calculate lengths of these past cycles to find shortest/longest
    // Note: 'pastCycles' usually contains just start/end dates. We need lengths.
    // Length = difference between start of cycle N and start of cycle N+1
    // (Or end date if available, but reliably start-to-start).

    final sortedCycles = List<Map<String, dynamic>>.from(pastCycles);
    sortedCycles.sort((a, b) {
      final dateA = DateTime.parse(a['start_date']);
      final dateB = DateTime.parse(b['start_date']);
      return dateA.compareTo(dateB);
    });

    int shortest = 100; // Arbitrary high
    int longest = 0;
    bool foundgap = false;

    for (int i = 0; i < sortedCycles.length - 1; i++) {
      final currentStart = DateTime.parse(sortedCycles[i]['start_date']);
      final nextStart = DateTime.parse(sortedCycles[i + 1]['start_date']);
      final length = nextStart.difference(currentStart).inDays;

      if (length > 0 && length < 100) {
        // Reasonable sanity check
        if (length < shortest) shortest = length;
        if (length > longest) longest = length;
        foundgap = true;
      }
    }

    if (!foundgap) return [];

    // Fertile range: [Start Day (Shortest - 18), End Day (Longest - 11)]
    // Indexes are 1-based usually (Day 1 = Start Date).
    // So if Start Day = 8, it means currentCycleStart + 7 days.

    final startDayIndex = shortest - 18;
    final endDayIndex = longest - 11;

    if (endDayIndex < startDayIndex)
      return []; // Should not happen typically unless cycles are very short/weird

    final List<DateTime> window = [];
    // Ensure we don't go into negative days if cycle is super short (e.g. shortest=15 -> start -3)
    // Though medically unlikely, handle math.
    final trustedStartIndex = startDayIndex < 1 ? 1 : startDayIndex;

    for (int i = trustedStartIndex; i <= endDayIndex; i++) {
      // Day 'i' means (i-1) days after start
      window.add(currentCycleStart.add(Duration(days: i - 1)));
    }
    return window;
  }

  /// Calculates the average cycle length from the last 3-6 cycles.
  /// Track at least 3-6 menstrual cycles.
  static int calculateAverageCycleLength(List<Map<String, dynamic>> cycles) {
    if (cycles.length < 2) {
      return defaultObservedCycleLength;
    }

    // Sort by date
    final sortedCycles = List<Map<String, dynamic>>.from(cycles);
    sortedCycles.sort((a, b) {
      final dateA = DateTime.parse(a['start_date']);
      final dateB = DateTime.parse(b['start_date']);
      return dateA.compareTo(dateB);
    });

    // We need gaps between cycles.
    // If we have N cycles, we have N-1 gaps/lengths.
    // We want to look at the *latest* gaps.
    // Logic: calculate all gaps, then take the last 6.

    List<int> lengths = [];

    for (int i = 0; i < sortedCycles.length - 1; i++) {
      final currentStart = DateTime.parse(sortedCycles[i]['start_date']);
      final nextStart = DateTime.parse(sortedCycles[i + 1]['start_date']);
      final difference = nextStart.difference(currentStart).inDays;

      if (difference > 0) {
        lengths.add(difference);
      }
    }

    if (lengths.isEmpty) return defaultObservedCycleLength;

    // Take up to last 6 cycles
    final recentLengths = lengths.length > 6
        ? lengths.sublist(lengths.length - 6)
        : lengths;

    // "Track at least 3...". Use available if < 3 but > 0?
    // The requirement says "Track at least 3-6... Add the lengths and divide".
    // If we have less than 3, we can still average them, it's just less accurate.
    // We will average what we have.

    int totalDays = recentLengths.fold(0, (sum, val) => sum + val);
    return (totalDays / recentLengths.length).round();
  }

  /// Calculates the average bleeding length from the last 3 bleeding cycles.
  static int calculateAverageBleedingLength(List<Map<String, dynamic>> cycles) {
    if (cycles.length < 2) {
      return defaultPeriodLength;
    }

    // Sort by date
    final sortedCycles = List<Map<String, dynamic>>.from(cycles);
    sortedCycles.sort((a, b) {
      final dateA = DateTime.parse(a['start_date']);
      final dateB = DateTime.parse(b['start_date']);
      return dateA.compareTo(dateB);
    });

    List<int> lengths = [];

    for (var cycle in sortedCycles) {
      if (cycle['end_date'] != null) {
        final start = DateTime.parse(cycle['start_date']);
        final end = DateTime.parse(cycle['end_date']);
        final length = end.difference(start).inDays + 1; // Inclusive
        if (length > 0) {
          lengths.add(length);
        }
      }
    }

    if (lengths.isEmpty) return defaultPeriodLength;

    // Take up to last 3 cycles (requirements say "average of last 3 bleeding cycles")
    final recentLengths = lengths.length > 3
        ? lengths.sublist(lengths.length - 3)
        : lengths;

    int totalDays = recentLengths.fold(0, (sum, val) => sum + val);
    return (totalDays / recentLengths.length).round();
  }

  /// Determines the current Menstrual Phase based on the day in the cycle.
  static MenstrualPhase getPhase(
    int dayInCycle,
    int cycleLength,
    int bleedingLength,
  ) {
    // If dayInCycle is 0 or negative (shouldn't happen with proper input but for safety)
    if (dayInCycle < 1) return MenstrualPhase.unknown;

    // Late / Delayed
    if (dayInCycle > cycleLength) {
      return MenstrualPhase(
        name: "Late Phase",
        description: "Your period is late based on your typical cycle length.",
        recommendation:
            "If no period arrives, consider testing for pregnancy or consulting a doctor if persistent.",
        colorHex: 0xFFFF9800, // Orange
      );
    }

    // 1. Menstrual Phase (Bleeding days)
    if (dayInCycle <= bleedingLength) {
      return MenstrualPhase(
        name: "Menstrual Phase",
        description: "Uterine lining sheds. Energy levels may be low.",
        recommendation:
            "Rest, stay hydrated, and manage mild cramps. Monitor flow intensity.",
        colorHex: 0xFFEF5350, // Red
      );
    }

    // 2. Ovulation Phase (Around Day 14)
    // "Around day 14, lasting 12-24 hours".
    // Let's assume standard 28 day cycle logic applies roughly for phases,
    // or we scale. But typically Ovulation is fixed 14 days before end.
    // If Cycle=28, Ovulation=14.
    // If Cycle=30, Ovulation=16.
    // Let's use the standard "14 days before next period" logic for identifying the day.
    int ovulationDay = cycleLength - lutealPhaseLength;
    if (dayInCycle == ovulationDay) {
      return MenstrualPhase(
        name: "Ovulation Phase",
        description: "Peak fertility. Mature egg is released.",
        recommendation:
            "High chance of conception. Consult doctor if pain is severe. Use protection if not planning pregnancy.",
        colorHex: 0xFF9C27B0, // Purple
      );
    }

    // 3. Follicular Phase (Days 1-13 approx, but effectively after bleeding until ovulation)
    if (dayInCycle < ovulationDay) {
      return MenstrualPhase(
        name: "Follicular Phase",
        description: "Follicles mature. Estrogen thickens uterine lining.",
        recommendation:
            "Estrogen rising brings more energy. Good time for exercise and productivity.",
        colorHex: 0xFF42A5F5, // Blue
      );
    }

    // 4. Luteal Phase (Day 15-28 approx, after ovulation)
    if (dayInCycle > ovulationDay) {
      return MenstrualPhase(
        name: "Luteal Phase",
        description:
            "Progesterone rises. Uterus prepares for potential implantation.",
        recommendation:
            "PMS symptoms (mood swings) possible. Eat calcium-rich foods, rest, and manage stress.",
        colorHex: 0xFF8D6E63, // Brown/Warm
      );
    }

    return MenstrualPhase.unknown;
  }
}

class MenstrualPhase {
  final String name;
  final String description;
  final String recommendation;
  final int colorHex;

  const MenstrualPhase({
    required this.name,
    required this.description,
    required this.recommendation,
    required this.colorHex,
  });

  static const unknown = MenstrualPhase(
    name: "Unknown Phase",
    description: "Cycle data needed",
    recommendation: "Log your period to track phases.",
    colorHex: 0xFF9E9E9E,
  );
}
