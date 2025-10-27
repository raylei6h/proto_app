import 'dart:async';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:proto_app/schedule_model.dart';

class ScheduleDatabase {
  static final ScheduleDatabase instance = ScheduleDatabase._init();
  static Database? _database;

  ScheduleDatabase._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('schedules.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future _createDB(Database db, int version) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT'; 
    const textType = 'TEXT NOT NULL';

    await db.execute('''
      CREATE TABLE schedules (
      id $idType, 
      petName $textType, 
      option $textType, 
      dateTime $textType
      )
      ''');
  }

  //insert a new sched
  Future<int> insertSchedule(Schedule schedule) async {
    final db = await instance.database;
    return await db.insert('schedules', schedule.toMap());
  }

  //get all scheds
  Future<List<Schedule>> getAllSchedules() async {
    final db = await instance.database;
    final result = await db.query('schedules', orderBy: 'dateTime ASC');
    return result.map((json) => Schedule.fromMap(json)).toList();
  }

  Future<List<Schedule>> readAllSchedules() async {
    final db = await instance.database;
    final result = await db.query('schedules');
    return result.map((e) => Schedule.fromMap(e)).toList();
  }

  //update an existing sched
  Future<int> updateSchedule(Schedule schedule) async {
    final db = await instance.database;
    return db.update('schedules', schedule.toMap(), where: 'id = ?', whereArgs: [schedule.id]);
  }

  //delete a sched
  Future<int> deleteSchedule(int id) async {
    final db = await instance.database;
    return await db.delete('schedules', where: 'id = ?', whereArgs: [id]);
  }

  //Close db
  Future close() async {
    final db = await instance.database;
    db.close();
  }
  
}