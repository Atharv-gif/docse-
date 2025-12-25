import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:flutter/foundation.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('docse_health.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 6,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const realType = 'REAL NOT NULL';
    const textType = 'TEXT NOT NULL';

    await db.execute('''
CREATE TABLE weight_entries (
  id $idType,
  weight $realType,
  date $textType
)
''');

    await db.execute('''
CREATE TABLE preferences (
  key $textType PRIMARY KEY,
  value $textType
)
''');

    await _createMenstrualTable(db);
    await _createMedicationTable(db);
    await _createMedicationLogsTable(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createMenstrualTable(db);
    }
    if (oldVersion < 3) {
      // Recreate table to fix NOT NULL constraint on end_date
      // Since feature was broken, we can drop and recreate without data loss concern for this specific table
      await db.execute('DROP TABLE IF EXISTS menstrual_cycles');
      await _createMenstrualTable(db);
    }
    if (oldVersion < 4) {
      await _createMedicationTable(db);
    }
    if (oldVersion < 5) {
      await _createMedicationLogsTable(db);
    }
    if (oldVersion < 6) {
      // Add frequency_data column to medications table
      try {
        await db.execute(
          'ALTER TABLE medications ADD COLUMN frequency_data TEXT',
        );
      } catch (e) {
        // Ignore if column already exists (can happen during development/hot restart)
        debugPrint('Migration error (safe to ignore if Duplicate Column): $e');
      }
    }
  }

  Future<void> _createMenstrualTable(Database db) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';
    const textTypeNullable = 'TEXT';

    await db.execute('''
CREATE TABLE menstrual_cycles (
  id $idType,
  start_date $textType,
  end_date $textTypeNullable
)
''');
  }

  Future<void> _createMedicationTable(Database db) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';
    const intType = 'INTEGER NOT NULL';
    const textTypeNullable = 'TEXT';

    await db.execute('''
CREATE TABLE medications (
  id $idType,
  name $textType,
  dosage $textType,
  type $textType,
  frequency $textType,
  time $textType,
  color $intType,
  frequency_data $textTypeNullable
)
''');
  }

  Future<void> _createMedicationLogsTable(Database db) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';
    const textTypeNullable = 'TEXT';
    const intType = 'INTEGER NOT NULL';

    await db.execute('''
CREATE TABLE IF NOT EXISTS medication_logs (
  id $idType,
  medication_id $intType,
  scheduled_date $textType,
  taken_time $textTypeNullable,
  status $textType
)
''');
  }

  // Weight Operations
  Future<int> addWeight(double weight, DateTime date) async {
    final db = await instance.database;
    return await db.insert('weight_entries', {
      'weight': weight,
      'date': date.toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getWeights() async {
    final db = await instance.database;
    return await db.query('weight_entries', orderBy: 'date ASC');
  }

  Future<int> deleteWeight(int id) async {
    final db = await instance.database;
    return await db.delete('weight_entries', where: 'id = ?', whereArgs: [id]);
  }

  // Preferences Operations (Target Weight)
  Future<void> setTargetWeight(double weight) async {
    final db = await instance.database;
    await db.insert('preferences', {
      'key': 'target_weight',
      'value': weight.toString(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<double?> getTargetWeight() async {
    final db = await instance.database;
    final result = await db.query(
      'preferences',
      where: 'key = ?',
      whereArgs: ['target_weight'],
    );

    if (result.isNotEmpty) {
      return double.tryParse(result.first['value'] as String);
    }
    return null;
  }

  // User Details Operations
  Future<void> setUserName(String name) async {
    final db = await instance.database;
    await db.insert('preferences', {
      'key': 'user_name',
      'value': name,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<String?> getUserName() async {
    final db = await instance.database;
    final result = await db.query(
      'preferences',
      where: 'key = ?',
      whereArgs: ['user_name'],
    );
    if (result.isNotEmpty) {
      return result.first['value'] as String;
    }
    return null;
  }

  Future<void> setUserDob(DateTime dob) async {
    final db = await instance.database;
    await db.insert('preferences', {
      'key': 'user_dob',
      'value': dob.toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<DateTime?> getUserDob() async {
    final db = await instance.database;
    final result = await db.query(
      'preferences',
      where: 'key = ?',
      whereArgs: ['user_dob'],
    );
    if (result.isNotEmpty) {
      return DateTime.tryParse(result.first['value'] as String);
    }
    return null;
  }

  Future<void> setUserSex(String sex) async {
    final db = await instance.database;
    await db.insert('preferences', {
      'key': 'user_sex',
      'value': sex,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<String?> getUserSex() async {
    final db = await instance.database;
    final result = await db.query(
      'preferences',
      where: 'key = ?',
      whereArgs: ['user_sex'],
    );
    if (result.isNotEmpty) {
      return result.first['value'] as String;
    }
    return null;
  }

  Future<void> setUserHeight(double heightCm) async {
    final db = await instance.database;
    await db.insert('preferences', {
      'key': 'user_height',
      'value': heightCm.toString(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<double?> getUserHeight() async {
    final db = await instance.database;
    final result = await db.query(
      'preferences',
      where: 'key = ?',
      whereArgs: ['user_height'],
    );
    if (result.isNotEmpty) {
      return double.tryParse(result.first['value'] as String);
    }
    return null;
  }

  // Menstrual Cycle Operations
  Future<int> addCycle(DateTime start, DateTime? end) async {
    final db = await instance.database;
    return await db.insert('menstrual_cycles', {
      'start_date': start.toIso8601String(),
      'end_date': end?.toIso8601String(), // Can be null
    });
  }

  Future<void> updateCycleEnd(int id, DateTime end) async {
    final db = await instance.database;
    await db.update('menstrual_cycles', {
      'end_date': end.toIso8601String(),
    }, where: 'id = ?');
  }

  Future<void> replaceAllCycles(List<Map<String, dynamic>> newCycles) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      // 1. Clear all existing
      await txn.delete('menstrual_cycles');

      // 2. Insert new
      for (var cycle in newCycles) {
        await txn.insert('menstrual_cycles', cycle);
      }
    });
  }

  Future<List<Map<String, dynamic>>> getCycles() async {
    final db = await instance.database;
    // Order by start_date DESC to get latest first
    return await db.query('menstrual_cycles', orderBy: 'start_date DESC');
  }

  Future<Map<String, dynamic>?> getLastCycle() async {
    final db = await instance.database;
    final result = await db.query(
      'menstrual_cycles',
      orderBy: 'start_date DESC',
      limit: 1,
    );
    if (result.isNotEmpty) {
      return result.first;
    }
    return null;
  }

  // Menstrual Settings Operations
  Future<void> setCycleLength(int days) async {
    final db = await instance.database;
    await db.insert('preferences', {
      'key': 'cycle_length',
      'value': days.toString(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<int?> getCycleLength() async {
    final db = await instance.database;
    final result = await db.query(
      'preferences',
      where: 'key = ?',
      whereArgs: ['cycle_length'],
    );
    if (result.isNotEmpty) {
      return int.tryParse(result.first['value'] as String);
    }
    return null;
  }

  Future<void> setBleedingLength(int days) async {
    final db = await instance.database;
    await db.insert('preferences', {
      'key': 'bleeding_length',
      'value': days.toString(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<int?> getBleedingLength() async {
    final db = await instance.database;
    final result = await db.query(
      'preferences',
      where: 'key = ?',
      whereArgs: ['bleeding_length'],
    );
    if (result.isNotEmpty) {
      return int.tryParse(result.first['value'] as String);
    }
    return null;
  }

  // Medication Operations
  Future<int> addMedication(Map<String, dynamic> medication) async {
    final db = await instance.database;
    return await db.insert('medications', medication);
  }

  Future<List<Map<String, dynamic>>> getMedications() async {
    final db = await instance.database;
    return await db.query('medications', orderBy: 'time ASC');
  }

  Future<int> updateMedication(Map<String, dynamic> medication) async {
    final db = await instance.database;
    final id = medication['id'];
    return await db.update(
      'medications',
      medication,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteMedication(int id) async {
    final db = await instance.database;
    return await db.delete('medications', where: 'id = ?', whereArgs: [id]);
  }

  // Medication Logs Operations
  Future<int> logMedication(
    int medicationId,
    DateTime scheduledDate,
    String status, {
    DateTime? takenTime,
  }) async {
    final db = await instance.database;

    // Check if log already exists for this medication and date
    final existing = await db.query(
      'medication_logs',
      where: 'medication_id = ? AND scheduled_date = ?',
      whereArgs: [
        medicationId,
        scheduledDate.toIso8601String().substring(0, 10),
      ],
    );

    if (existing.isNotEmpty) {
      // Update existing log
      return await db.update(
        'medication_logs',
        {'status': status, 'taken_time': takenTime?.toIso8601String()},
        where: 'id = ?',
        whereArgs: [existing.first['id']],
      );
    } else {
      // Insert new log
      return await db.insert('medication_logs', {
        'medication_id': medicationId,
        'scheduled_date': scheduledDate.toIso8601String().substring(0, 10),
        'taken_time': takenTime?.toIso8601String(),
        'status': status,
      });
    }
  }

  Future<List<Map<String, dynamic>>> getMedicationLogsForDate(
    DateTime date,
  ) async {
    final db = await instance.database;
    final dateStr = date.toIso8601String().substring(0, 10);
    return await db.query(
      'medication_logs',
      where: 'scheduled_date = ?',
      whereArgs: [dateStr],
    );
  }

  Future<Map<String, dynamic>> getMedicationStats(int days) async {
    final db = await instance.database;
    final now = DateTime.now();
    final startDate = now.subtract(Duration(days: days));
    final startDateStr = startDate.toIso8601String().substring(0, 10);
    final endDateStr = now.toIso8601String().substring(0, 10);

    // Get all logs in the period
    final logs = await db.query(
      'medication_logs',
      where: 'scheduled_date >= ? AND scheduled_date <= ?',
      whereArgs: [startDateStr, endDateStr],
    );

    final total = logs.length;
    final taken = logs.where((log) => log['status'] == 'taken').length;
    final adherence = total > 0 ? (taken / total * 100).round() : 0;

    return {
      'total': total,
      'taken': taken,
      'skipped': logs.where((log) => log['status'] == 'skipped').length,
      'adherence': adherence,
    };
  }

  Future<Map<String, dynamic>> getTodayMedicationStats() async {
    final db = await instance.database;
    final today = DateTime.now();
    final todayStr = today.toIso8601String().substring(0, 10);

    // Get all active medications
    final medications = await getMedications();
    final activeMeds = medications.length;

    // Get today's logs
    final logs = await db.query(
      'medication_logs',
      where: 'scheduled_date = ?',
      whereArgs: [todayStr],
    );

    final taken = logs.where((log) => log['status'] == 'taken').length;

    return {
      'active': activeMeds,
      'total': activeMeds,
      'taken': taken,
      'pending': activeMeds - taken,
    };
  }

  Future<String?> getMedicationStatusForDate(
    int medicationId,
    DateTime date,
  ) async {
    final db = await instance.database;
    final dateStr = date.toIso8601String().substring(0, 10);

    final result = await db.query(
      'medication_logs',
      where: 'medication_id = ? AND scheduled_date = ?',
      whereArgs: [medicationId, dateStr],
    );

    if (result.isNotEmpty) {
      return result.first['status'] as String;
    }
    return null;
  }
}
