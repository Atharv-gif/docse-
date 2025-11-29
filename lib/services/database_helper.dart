import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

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

    return await openDatabase(path, version: 1, onCreate: _createDB);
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
}
