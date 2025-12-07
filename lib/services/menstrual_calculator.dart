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
  /// Some sources say 5 days leading up to ovulation + ovulation day + 1 day after.
  /// Let's use a 6-day window: 5 days before ovulation and ovulation day itself.
  static List<DateTime> calculateFertileWindow(DateTime ovulationDate) {
    return List.generate(6, (index) {
      // 5 days before (index 5) down to 0 days before (index 0)
      // index 0 -> ovulation - 5 days
      // index 5 -> ovulation
      return ovulationDate.subtract(Duration(days: 5 - index));
    });
  }

  /// Calculates the average cycle length from a list of cycles.
  /// Cycles should be a list of Maps with 'start_date'.
  /// Returns defaultObservedCycleLength if there are not enough cycles (< 2) to calculate gaps.
  static int calculateAverageCycleLength(List<Map<String, dynamic>> cycles) {
    if (cycles.length < 2) {
      return defaultObservedCycleLength;
    }

    // Sort by date just in case
    final sortedCycles = List<Map<String, dynamic>>.from(cycles);
    sortedCycles.sort((a, b) {
      final dateA = DateTime.parse(a['start_date']);
      final dateB = DateTime.parse(b['start_date']);
      return dateA.compareTo(dateB);
    });

    int totalDays = 0;
    int gaps = 0;

    for (int i = 0; i < sortedCycles.length - 1; i++) {
      final currentStart = DateTime.parse(sortedCycles[i]['start_date']);
      final nextStart = DateTime.parse(sortedCycles[i + 1]['start_date']);
      final difference = nextStart.difference(currentStart).inDays;

      // Filter out unreasonable cycle lengths (e.g. missed log for months) if needed
      // For now, accept all positive differences
      if (difference > 0) {
        totalDays += difference;
        gaps++;
      }
    }

    if (gaps == 0) return defaultObservedCycleLength;

    return (totalDays / gaps).round();
  }
}
