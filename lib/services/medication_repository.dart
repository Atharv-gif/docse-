import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:flutter/foundation.dart';
import 'database_helper.dart';

class MedicationRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<int> addMedication(Map<String, dynamic> medication) =>
      _dbHelper.addMedication(medication);

  Future<List<Map<String, dynamic>>> getMedications() =>
      _dbHelper.getMedications();

  Future<List<Map<String, dynamic>>> getMedicationsForDate(
    DateTime date,
  ) async {
    final meds = await _dbHelper.getMedications();

    return meds.where((med) {
      final frequencyType = med['frequency'] as String;

      // Always show daily medications
      if (frequencyType == 'Daily') return true;

      // Check frequency data for other types
      if (med['frequency_data'] != null) {
        try {
          final data =
              jsonDecode(med['frequency_data']) as Map<String, dynamic>;

          if (frequencyType == 'Weekly') {
            final weeklyData = data['weekly'];
            if (weeklyData != null && weeklyData['days'] != null) {
              final days = weeklyData['days'] as Map<String, dynamic>;
              final dayName = DateFormat('EEEE').format(date).toLowerCase();
              return days.containsKey(dayName);
            }
          }

          if (frequencyType == 'Monthly') {
            final monthlyData = data['monthly'];
            if (monthlyData != null && monthlyData['dates'] != null) {
              final dates = monthlyData['dates'] as Map<String, dynamic>;
              final dayDate = date.day.toString();
              return dates.containsKey(dayDate);
            }
          }
        } catch (e) {
          debugPrint('Error parsing frequency data: $e');
          return true; // Fallback to showing if error
        }
      }

      return true; // Default fallback
    }).toList();
  }

  Future<int> updateMedication(Map<String, dynamic> medication) =>
      _dbHelper.updateMedication(medication);

  Future<int> deleteMedication(int id) => _dbHelper.deleteMedication(id);

  // Medication Logging
  Future<int> logMedication(
    int medicationId,
    DateTime scheduledDate,
    String status, {
    DateTime? takenTime,
  }) => _dbHelper.logMedication(
    medicationId,
    scheduledDate,
    status,
    takenTime: takenTime,
  );

  Future<String?> getMedicationStatusForDate(int medicationId, DateTime date) =>
      _dbHelper.getMedicationStatusForDate(medicationId, date);

  // Statistics
  Future<Map<String, dynamic>> getTodayStats() async {
    final today = DateTime.now();

    // 0. Get ALL medications for "Active" count
    final allMeds = await getMedications();

    // 1. Get medications scheduled for TODAY only
    final todayMeds = await getMedicationsForDate(today);
    final total = todayMeds.length;

    // 2. Count how many of THESE are taken
    int taken = 0;
    for (final med in todayMeds) {
      final status = await getMedicationStatusForDate(med['id'], today);
      if (status == 'taken') {
        taken++;
      }
    }

    return {
      'active': allMeds.length, // "Active" now implies Total Registered Meds
      'total': total,
      'taken': taken,
      'pending': total - taken,
    };
  }

  Future<Map<String, dynamic>> getAdherenceStats(int days) =>
      _dbHelper.getMedicationStats(days);
}
