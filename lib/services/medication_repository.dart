import 'database_helper.dart';

class MedicationRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<int> addMedication(Map<String, dynamic> medication) =>
      _dbHelper.addMedication(medication);

  Future<List<Map<String, dynamic>>> getMedications() =>
      _dbHelper.getMedications();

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
  Future<Map<String, dynamic>> getTodayStats() =>
      _dbHelper.getTodayMedicationStats();

  Future<Map<String, dynamic>> getAdherenceStats(int days) =>
      _dbHelper.getMedicationStats(days);
}
