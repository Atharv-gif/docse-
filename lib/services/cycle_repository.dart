import 'database_helper.dart';
import 'menstrual_calculator.dart';

class CycleRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<int> addCycle(DateTime start, DateTime? end) async {
    return await _dbHelper.addCycle(start, end);
  }

  Future<void> endCycle(int id, DateTime end) async {
    await _dbHelper.updateCycleEnd(id, end);
  }

  Future<void> replaceAllCycles(List<Map<String, dynamic>> newCycles) async {
    await _dbHelper.replaceAllCycles(newCycles);
  }

  Future<List<Map<String, dynamic>>> getCycles() async {
    return await _dbHelper.getCycles();
  }

  Future<Map<String, dynamic>?> getCurrentCycle() async {
    final lastCycle = await _dbHelper.getLastCycle();
    if (lastCycle != null && lastCycle['end_date'] == null) {
      return lastCycle;
    }
    return null;
  }

  Future<Map<String, dynamic>?> getLastCycle() async {
    return await _dbHelper.getLastCycle();
  }

  Future<int> getCalculatedCycleLength() async {
    // 1. Try to get user setting
    final setting = await _dbHelper.getCycleLength();
    if (setting != null) return setting;

    // 2. Calculate average from history
    final cycles = await _dbHelper.getCycles();
    if (cycles.length >= 2) {
      return MenstrualCycleCalculator.calculateAverageCycleLength(cycles);
    }

    // 3. Fallback to default
    return MenstrualCycleCalculator.defaultObservedCycleLength;
  }

  Future<int?> getCycleLength() async {
    return await _dbHelper.getCycleLength();
  }

  Future<int> getBleedingLength() async {
    final setting = await _dbHelper.getBleedingLength();
    if (setting != null) return setting;

    // Calculate average from history
    final cycles = await _dbHelper.getCycles();
    if (cycles.isNotEmpty) {
      return MenstrualCycleCalculator.calculateAverageBleedingLength(cycles);
    }

    return MenstrualCycleCalculator.defaultPeriodLength;
  }

  Future<void> setCycleLength(int days) async {
    await _dbHelper.setCycleLength(days);
  }

  Future<void> setBleedingLength(int days) async {
    await _dbHelper.setBleedingLength(days);
  }
}
