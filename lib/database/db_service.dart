


import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/place_model.dart';
import '../models/user_profile_model.dart';

class DbService {
  static final DbService _instance = DbService._internal();
  factory DbService() => _instance;
  DbService._internal();

  Database? _db;


  Future<Database> get database async {
    _db ??= await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'gezi_app.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  
  Future<void> _onCreate(Database db, int version) async {
    // Favori / ziyaret edilen yerler
    await db.execute('''
      CREATE TABLE places (
        place_id     TEXT PRIMARY KEY,
        name         TEXT NOT NULL,
        address      TEXT,
        lat          REAL,
        lng          REAL,
        rating       REAL DEFAULT 0,
        user_ratings_total INTEGER DEFAULT 0,
        photo_ref    TEXT,
        types        TEXT,
        is_open      INTEGER DEFAULT 0,
        is_favorite  INTEGER DEFAULT 0,
        website      TEXT,
        phone_number TEXT,
        opening_hours TEXT,
        saved_at     TEXT DEFAULT (datetime('now'))
      )
    ''');

    
    await db.execute('''
      CREATE TABLE profile (
        id               INTEGER PRIMARY KEY AUTOINCREMENT,
        name             TEXT DEFAULT 'Gezgin',
        email            TEXT DEFAULT '',
        avatar_path      TEXT,
        total_visits     INTEGER DEFAULT 0,
        total_routes     INTEGER DEFAULT 0,
        total_km         REAL DEFAULT 0,
        preferred_radius TEXT DEFAULT '5000',
        favorite_types   TEXT DEFAULT ''
      )
    ''');

    
    await db.execute('''
      CREATE TABLE search_history (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        query      TEXT NOT NULL,
        lat        REAL,
        lng        REAL,
        radius     INTEGER,
        searched_at TEXT DEFAULT (datetime('now'))
      )
    ''');

    
    await db.insert('profile', {
      'name': 'Gezgin',
      'email': '',
      'total_visits': 0,
      'total_routes': 0,
      'total_km': 0.0,
      'preferred_radius': '5000',
    });
  }



  Future<List<PlaceModel>> getFavorites() async {
    final db = await database;
    final rows = await db.query(
      'places',
      where: 'is_favorite = 1',
      orderBy: 'saved_at DESC',
    );
    return rows.map(PlaceModel.fromDb).toList();
  }

  // Yeri favorilere ekle / çıkar
  Future<void> toggleFavorite(PlaceModel place) async {
    final db = await database;
    final existing = await db.query(
      'places',
      where: 'place_id = ?',
      whereArgs: [place.placeId],
    );

    if (existing.isEmpty) {
      await db.insert('places', place.copyWithFavorite(true).toDb());
    } else {
      final current = (existing.first['is_favorite'] as int?) ?? 0;
      await db.update(
        'places',
        {'is_favorite': current == 1 ? 0 : 1},
        where: 'place_id = ?',
        whereArgs: [place.placeId],
      );
    }
  }

  /// Belirli bir yerin favori durumunu kontrol et
  Future<bool> isFavorite(String placeId) async {
    final db = await database;
    final rows = await db.query(
      'places',
      columns: ['is_favorite'],
      where: 'place_id = ?',
      whereArgs: [placeId],
    );
    if (rows.isEmpty) return false;
    return (rows.first['is_favorite'] as int?) == 1;
  }

 
  Future<UserProfile> getProfile() async {
    final db = await database;
    final rows = await db.query('profile', limit: 1);
    if (rows.isEmpty) return UserProfile();
    return UserProfile.fromDb(rows.first);
  }


  Future<void> updateProfile(UserProfile profile) async {
    final db = await database;
    await db.update(
      'profile',
      profile.toDb(),
      where: 'id = ?',
      whereArgs: [profile.id ?? 1],
    );
  }

  /// İstatistikleri artır (rota oluşturulunca çağrılır)
  Future<void> incrementStats({int visits = 0, int routes = 0, double km = 0}) async {
    final db = await database;
    await db.rawUpdate('''
      UPDATE profile SET
        total_visits = total_visits + ?,
        total_routes = total_routes + ?,
        total_km     = total_km + ?
      WHERE id = 1
    ''', [visits, routes, km]);
  }


  Future<void> saveSearchHistory({
    required String query,
    double? lat,
    double? lng,
    int? radius,
  }) async {
    final db = await database;
    await db.insert('search_history', {
      'query': query,
      'lat': lat,
      'lng': lng,
      'radius': radius,
    });
    await db.rawDelete('''
      DELETE FROM search_history WHERE id NOT IN (
        SELECT id FROM search_history ORDER BY searched_at DESC LIMIT 20
      )
    ''');
  }

  /// Son aramaları getir
  Future<List<Map<String, dynamic>>> getSearchHistory() async {
    final db = await database;
    return db.query('search_history', orderBy: 'searched_at DESC', limit: 10);
  }

  /// Tüm arama geçmişini temizle
  Future<void> clearSearchHistory() async {
    final db = await database;
    await db.delete('search_history');
  }
}

extension PlaceModelX on PlaceModel {
  PlaceModel copyWithFavorite(bool fav) => PlaceModel(
        placeId: placeId,
        name: name,
        address: address,
        lat: lat,
        lng: lng,
        rating: rating,
        userRatingsTotal: userRatingsTotal,
        photoRef: photoRef,
        types: types,
        isOpen: isOpen,
        distanceKm: distanceKm,
        isFavorite: fav,
        website: website,
        phoneNumber: phoneNumber,
        openingHours: openingHours,
      );
}
