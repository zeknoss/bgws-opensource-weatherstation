import 'package:sqflite/sqflite.dart';
import 'dart:math';

Future<Database> db() async {
  var db = await openDatabase(
    'bgws.db',
    version: 1,
    onCreate: (db, version) async {
      await db.execute('''
        CREATE TABLE readings (
          id INTEGER PRIMARY KEY,
          temperature DOUBLE NOT NULL,
          humidity INTEGER NOT NULL,
          wind_spd DOUBLE NOT NULL,
          pressure INTEGER NOT NULL,
          wind_dir INTEGER NOT NULL,
          created_on INTEGER NOT NULL DEFAULT (unixepoch())
        )
      ''');
      await db.execute('''
        CREATE TABLE hourly_avg (
          id INTEGER PRIMARY KEY,
          temperature DOUBLE NOT NULL,
          humidity INTEGER NOT NULL,
          wind_spd DOUBLE NOT NULL,
          pressure INTEGER NOT NULL,
          wind_dir INTEGER NOT NULL,
          samples INTEGER NOT NULL,
          hour_bucket INTEGER NOT NULL
        )
      ''');
    },
  );
  return db;
}

double calculateCircularMean(List<double> anglesInDegrees) {
  if (anglesInDegrees.isEmpty) return 0.0;

  double sinSum = 0.0;
  double cosSum = 0.0;

  for (final angle in anglesInDegrees) {
    final radians = angle * (pi / 180.0);
    sinSum += sin(radians);
    cosSum += cos(radians);
  }

  // atan2 returns radians in [-pi, pi]
  final avgRadians = atan2(sinSum / anglesInDegrees.length, cosSum / anglesInDegrees.length);
  
  // Convert back to degrees and normalize to [0, 360)
  final avgDegrees = avgRadians * (180.0 / pi);
  return (avgDegrees + 360.0) % 360.0;
}

Future<void> aggregateCompletedHours(Database db) async {
  // Get the start of the current hour in milliseconds so we don't merge an incomplete hour
  final now = DateTime.now().millisecondsSinceEpoch;
  final currentHourStart = now - (now % 3600000);

  await db.transaction((txn) async {
    // 1. Compute averages for all completed hours and insert into hourly table
    await txn.rawInsert('''
      INSERT OR REPLACE INTO hourly_avg (
        hour_timestamp, avg_temp, avg_humidity, avg_wind_spd, avg_pressure, sample_count
      )
      SELECT 
        (timestamp / 3600000) * 3600000 AS hour_bucket,
        AVG(temperature),
        AVG(humidity),
        AVG(wind_spd),
        AVG(pressure),
        COUNT(*)
      FROM raw_readings
      WHERE timestamp < ?
      GROUP BY hour_bucket
    ''', [currentHourStart]);

    // 2. Delete the merged raw readings to keep the database tiny
    await txn.delete(
      'raw_readings',
      where: 'timestamp < ?',
      whereArgs: [currentHourStart],
    );
  });
}
