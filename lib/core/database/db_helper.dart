import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../models/tracked_point.dart';
import '../../models/tourist_spot.dart';
import '../../models/achievement.dart';
import '../../models/user_stats.dart';
import '../../models/discovery_photo.dart';

class DbHelper {
  static final DbHelper instance = DbHelper._init();
  static Database? _database;

  DbHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('mapa_descoberta.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    // Inicialização multiplataforma (Windows, macOS, Linux usam ffi)
    if (!kIsWeb &&
        (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 4,
      onCreate: _createDB,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          try {
            await db.execute('ALTER TABLE tracked_points ADD COLUMN userId TEXT');
          } catch (_) {}
          try {
            await db.execute('ALTER TABLE user_stats ADD COLUMN userId TEXT');
          } catch (_) {}
        }
        if (oldVersion < 4) {
          try {
            await _createPhotosTable(db);
          } catch (_) {}
        }
      },
    );
  }

  Future<void> _createDB(Database db, int version) async {
    // Tabela de pontos rastreados (névoa e calor)
    await db.execute('''
      CREATE TABLE tracked_points (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userId TEXT,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        timestamp INTEGER NOT NULL,
        accuracy REAL,
        speed REAL,
        altitude REAL
      )
    ''');

    // Índice para busca espacial rápida
    await db.execute('''
      CREATE INDEX idx_lat_lng ON tracked_points (latitude, longitude)
    ''');
    await db.execute('''
      CREATE INDEX idx_user_lat_lng ON tracked_points (userId, latitude, longitude)
    ''');

    // Tabela de pontos turísticos e históricos
    await db.execute('''
      CREATE TABLE tourist_spots (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        shortHistory TEXT NOT NULL,
        funFact TEXT NOT NULL,
        xpReward INTEGER NOT NULL,
        iconEmoji TEXT NOT NULL,
        isUnlocked INTEGER NOT NULL,
        unlockedAt INTEGER
      )
    ''');

    // Tabela de Conquistas
    await db.execute('''
      CREATE TABLE achievements (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        iconEmoji TEXT NOT NULL,
        xpReward INTEGER NOT NULL,
        targetValue REAL NOT NULL,
        currentValue REAL NOT NULL,
        isUnlocked INTEGER NOT NULL,
        unlockedAt INTEGER
      )
    ''');

    // Tabela de estatísticas gerais do usuário
    await db.execute('''
      CREATE TABLE user_stats (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userId TEXT,
        totalDistanceMeters REAL NOT NULL,
        totalAreaM2 REAL NOT NULL,
        totalPointsTracked INTEGER NOT NULL,
        totalPoisUnlocked INTEGER NOT NULL,
        totalXp INTEGER NOT NULL
      )
    ''');

    // Insere linha padrão de stats
    await db.insert('user_stats', {
      'id': 1,
      'userId': null,
      'totalDistanceMeters': 0.0,
      'totalAreaM2': 0.0,
      'totalPointsTracked': 0,
      'totalPoisUnlocked': 0,
      'totalXp': 0,
    });

    // Cria tabela de fotos e descobertas do usuário
    await _createPhotosTable(db);

    // Popula conquistas iniciais
    await _seedAchievements(db);
  }

  Future<void> _seedAchievements(Database db) async {
    final achievements = [
      Achievement(
        id: 'ach_first_steps',
        title: 'Primeiros Passos',
        description: 'Explore seus primeiros 50 metros no mapa.',
        iconEmoji: '👟',
        xpReward: 50,
        targetValue: 50.0,
      ),
      Achievement(
        id: 'ach_kilometer_1',
        title: 'Caminhante Urbano',
        description: 'Percorra 1 quilômetro explorando ruas e praças.',
        iconEmoji: '🏃',
        xpReward: 150,
        targetValue: 1000.0,
      ),
      Achievement(
        id: 'ach_kilometer_5',
        title: 'Maratonista Cartógrafo',
        description: 'Percorra um total acumulado de 5 quilômetros.',
        iconEmoji: '🏅',
        xpReward: 400,
        targetValue: 5000.0,
      ),
      Achievement(
        id: 'ach_first_poi',
        title: 'Historiador Mirim',
        description: 'Descubra e desbloqueie seu 1º Ponto Turístico.',
        iconEmoji: '🏛️',
        xpReward: 100,
        targetValue: 1.0,
      ),
      Achievement(
        id: 'ach_three_pois',
        title: 'Turista Conhecedor',
        description: 'Descubra 3 Pontos Históricos da cidade.',
        iconEmoji: '🗺️',
        xpReward: 250,
        targetValue: 3.0,
      ),
      Achievement(
        id: 'ach_five_pois',
        title: 'Mestre da História',
        description: 'Descubra 5 Pontos Turísticos locais.',
        iconEmoji: '👑',
        xpReward: 500,
        targetValue: 5.0,
      ),
    ];

    for (final ach in achievements) {
      await db.insert('achievements', ach.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  // --- MÉTODOS DE PONTOS RASTREADOS ---

  Future<int> insertTrackedPoint(TrackedPoint point) async {
    final db = await database;
    return await db.insert('tracked_points', point.toMap());
  }

  Future<List<TrackedPoint>> getAllTrackedPoints({String? userId}) async {
    final db = await database;
    List<Map<String, dynamic>> maps;
    if (userId != null && userId.isNotEmpty) {
      maps = await db.query(
        'tracked_points',
        where: 'userId = ? OR userId IS NULL',
        whereArgs: [userId],
        orderBy: 'timestamp ASC',
      );
    } else {
      maps = await db.query(
        'tracked_points',
        orderBy: 'timestamp ASC',
      );
    }
    return maps.map((map) => TrackedPoint.fromMap(map)).toList();
  }

  // --- MÉTODOS DE PONTOS TURÍSTICOS ---

  Future<List<TouristSpot>> getAllTouristSpots() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('tourist_spots');
    return maps.map((map) => TouristSpot.fromMap(map)).toList();
  }

  Future<void> insertOrUpdateTouristSpots(List<TouristSpot> spots) async {
    final db = await database;
    final batch = db.batch();
    for (final spot in spots) {
      batch.insert('tourist_spots', spot.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await batch.commit(noResult: true);
  }

  Future<void> replaceFakeTouristSpots(List<TouristSpot> realSpots) async {
    final db = await database;
    // Remove pontos simulados/inventados anteriores
    await db.delete('tourist_spots', where: "id LIKE 'spot_%'");
    final batch = db.batch();
    for (final spot in realSpots) {
      batch.insert('tourist_spots', spot.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await batch.commit(noResult: true);
  }

  Future<void> markTouristSpotUnlocked(String id, DateTime unlockedAt) async {
    final db = await database;
    await db.update(
      'tourist_spots',
      {
        'isUnlocked': 1,
        'unlockedAt': unlockedAt.millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // --- MÉTODOS DE CONQUISTAS ---

  Future<List<Achievement>> getAllAchievements() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('achievements');
    return maps.map((map) => Achievement.fromMap(map)).toList();
  }

  Future<void> updateAchievementProgress(
    String id,
    double currentValue, {
    bool isUnlocked = false,
    DateTime? unlockedAt,
  }) async {
    final db = await database;
    final values = <String, dynamic>{'currentValue': currentValue};
    if (isUnlocked) {
      values['isUnlocked'] = 1;
      values['unlockedAt'] =
          (unlockedAt ?? DateTime.now()).millisecondsSinceEpoch;
    }
    await db.update('achievements', values, where: 'id = ?', whereArgs: [id]);
  }

  // --- MÉTODOS DE ESTATÍSTICAS ---

  Future<UserStats> getUserStats({String? userId}) async {
    final db = await database;
    List<Map<String, dynamic>> maps;
    if (userId != null && userId.isNotEmpty) {
      maps = await db.query('user_stats',
          where: 'userId = ?', whereArgs: [userId], limit: 1);
      if (maps.isEmpty) {
        final initial = {
          'userId': userId,
          'totalDistanceMeters': 0.0,
          'totalAreaM2': 0.0,
          'totalPointsTracked': 0,
          'totalPoisUnlocked': 0,
          'totalXp': 0,
        };
        await db.insert('user_stats', initial);
        return UserStats();
      }
    } else {
      maps = await db.query('user_stats', where: 'id = 1', limit: 1);
    }

    if (maps.isNotEmpty) {
      final map = maps.first;
      return UserStats(
        totalDistanceMeters: (map['totalDistanceMeters'] as num).toDouble(),
        totalAreaM2: (map['totalAreaM2'] as num).toDouble(),
        totalPointsTracked: map['totalPointsTracked'] as int,
        totalPoisUnlocked: map['totalPoisUnlocked'] as int,
        totalXp: map['totalXp'] as int,
      );
    }
    return UserStats();
  }

  Future<void> updateUserStats(UserStats stats, {String? userId}) async {
    final db = await database;
    final values = {
      'totalDistanceMeters': stats.totalDistanceMeters,
      'totalAreaM2': stats.totalAreaM2,
      'totalPointsTracked': stats.totalPointsTracked,
      'totalPoisUnlocked': stats.totalPoisUnlocked,
      'totalXp': stats.totalXp,
    };
    if (userId != null && userId.isNotEmpty) {
      final count = await db.update(
        'user_stats',
        values,
        where: 'userId = ?',
        whereArgs: [userId],
      );
      if (count == 0) {
        await db.insert('user_stats', {...values, 'userId': userId});
      }
    } else {
      await db.update(
        'user_stats',
        values,
        where: 'id = 1',
      );
    }
  }

  Future<void> clearAllData({String? userId}) async {
    final db = await database;
    if (userId != null && userId.isNotEmpty) {
      await db.delete('tracked_points', where: 'userId = ?', whereArgs: [userId]);
      await db.delete('user_stats', where: 'userId = ?', whereArgs: [userId]);
    } else {
      await db.delete('tracked_points');
      await db.update('tourist_spots', {'isUnlocked': 0, 'unlockedAt': null});
      await db.update('achievements',
          {'currentValue': 0.0, 'isUnlocked': 0, 'unlockedAt': null});
      await db.update('user_stats', {
        'totalDistanceMeters': 0.0,
        'totalAreaM2': 0.0,
        'totalPointsTracked': 0,
        'totalPoisUnlocked': 0,
        'totalXp': 0,
      });
    }
  }

  Future<void> _createPhotosTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS discovery_photos (
        id TEXT PRIMARY KEY,
        userId TEXT,
        userName TEXT,
        locationName TEXT NOT NULL,
        comment TEXT,
        localImagePath TEXT,
        imageBase64 TEXT,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        timestamp INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_photos_user ON discovery_photos (userId)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_photos_lat_lng ON discovery_photos (latitude, longitude)
    ''');
  }

  Future<int> insertDiscoveryPhoto(DiscoveryPhoto photo) async {
    final db = await database;
    return await db.insert(
      'discovery_photos',
      photo.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<DiscoveryPhoto>> getAllDiscoveryPhotos({String? userId}) async {
    final db = await database;
    final List<Map<String, dynamic>> maps;
    if (userId != null && userId.isNotEmpty) {
      maps = await db.query(
        'discovery_photos',
        where: 'userId = ? OR userId IS NULL OR userId = ""',
        whereArgs: [userId],
        orderBy: 'timestamp DESC',
      );
    } else {
      maps = await db.query(
        'discovery_photos',
        orderBy: 'timestamp DESC',
      );
    }
    return maps.map((m) => DiscoveryPhoto.fromMap(m)).toList();
  }

  Future<void> deleteDiscoveryPhoto(String photoId) async {
    final db = await database;
    await db.delete('discovery_photos', where: 'id = ?', whereArgs: [photoId]);
  }
}
