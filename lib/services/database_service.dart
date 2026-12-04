import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sound_harbor/models/playlist.dart';
import 'package:sound_harbor/models/track.dart';

/// On-device SQLite persistence for offline tracks, favorites, playlists,
/// and search history — zero server required.
class DatabaseService {
  Database? _db;

  Future<Database> get _database async {
    final existing = _db;
    if (existing != null && existing.isOpen) {
      return existing;
    }
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, 'sound_harbor.db');
    final opened = await openDatabase(
      fullPath,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE downloaded_tracks (
            id TEXT PRIMARY KEY,
            source_id TEXT NOT NULL,
            source_name TEXT NOT NULL,
            title TEXT NOT NULL,
            artist TEXT NOT NULL,
            album TEXT,
            duration_ms INTEGER,
            artwork_url TEXT,
            stream_url TEXT,
            download_url TEXT,
            is_downloadable INTEGER NOT NULL DEFAULT 1,
            requires_resolve INTEGER NOT NULL DEFAULT 0,
            license TEXT,
            format TEXT,
            file_size_bytes INTEGER,
            local_file_path TEXT NOT NULL,
            downloaded_at INTEGER NOT NULL,
            collection_id TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE favorites (
            id TEXT PRIMARY KEY,
            source_id TEXT NOT NULL,
            source_name TEXT NOT NULL,
            title TEXT NOT NULL,
            artist TEXT NOT NULL,
            album TEXT,
            duration_ms INTEGER,
            artwork_url TEXT,
            stream_url TEXT,
            download_url TEXT,
            is_downloadable INTEGER NOT NULL DEFAULT 1,
            requires_resolve INTEGER NOT NULL DEFAULT 0,
            license TEXT,
            format TEXT,
            file_size_bytes INTEGER,
            local_file_path TEXT,
            downloaded_at INTEGER,
            collection_id TEXT,
            added_at INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE playlists (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            created_at INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE playlist_tracks (
            playlist_id INTEGER NOT NULL,
            track_id TEXT NOT NULL,
            source_id TEXT NOT NULL,
            source_name TEXT NOT NULL,
            title TEXT NOT NULL,
            artist TEXT NOT NULL,
            album TEXT,
            duration_ms INTEGER,
            artwork_url TEXT,
            stream_url TEXT,
            download_url TEXT,
            is_downloadable INTEGER NOT NULL DEFAULT 1,
            requires_resolve INTEGER NOT NULL DEFAULT 0,
            license TEXT,
            format TEXT,
            file_size_bytes INTEGER,
            local_file_path TEXT,
            downloaded_at INTEGER,
            collection_id TEXT,
            added_at INTEGER NOT NULL,
            PRIMARY KEY (playlist_id, track_id),
            FOREIGN KEY (playlist_id) REFERENCES playlists(id) ON DELETE CASCADE
          )
        ''');

        await db.execute('''
          CREATE TABLE search_history (
            query TEXT PRIMARY KEY,
            searched_at INTEGER NOT NULL
          )
        ''');
      },
    );
    _db = opened;
    return opened;
  }

  // -------------------- Downloaded Tracks --------------------

  Future<void> upsertDownloadedTrack(Track track) async {
    final db = await _database;
    final map = track.toDbMap();
    map['downloaded_at'] ??= DateTime.now().millisecondsSinceEpoch;
    await db.insert(
      'downloaded_tracks',
      map,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Track?> getDownloadedTrack(String trackId) async {
    final db = await _database;
    final rows = await db.query(
      'downloaded_tracks',
      where: 'id = ?',
      whereArgs: [trackId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final track = Track.fromDbMap(rows.first);
    final path = track.localFilePath;
    if (path == null || !File(path).existsSync()) {
      await deleteDownloadedTrack(trackId);
      return null;
    }
    return track;
  }

  Future<List<Track>> getDownloadedTracks() async {
    final db = await _database;
    final rows = await db.query(
      'downloaded_tracks',
      orderBy: 'downloaded_at DESC',
    );
    final valid = <Track>[];
    for (final row in rows) {
      final track = Track.fromDbMap(row);
      final path = track.localFilePath;
      if (path != null && File(path).existsSync()) {
        valid.add(track);
      } else {
        await db.delete(
          'downloaded_tracks',
          where: 'id = ?',
          whereArgs: [track.id],
        );
      }
    }
    return valid;
  }

  Future<void> deleteDownloadedTrack(String trackId) async {
    final db = await _database;
    await db.delete(
      'downloaded_tracks',
      where: 'id = ?',
      whereArgs: [trackId],
    );
  }

  // -------------------- Favorites --------------------

  Future<bool> isFavorite(String trackId) async {
    final db = await _database;
    final rows = await db.query(
      'favorites',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [trackId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<List<Track>> getFavorites() async {
    final db = await _database;
    final rows = await db.query('favorites', orderBy: 'added_at DESC');
    return rows.map(Track.fromDbMap).toList(growable: false);
  }

  Future<bool> toggleFavorite(Track track) async {
    final db = await _database;
    final exists = await isFavorite(track.id);
    if (exists) {
      await db.delete('favorites', where: 'id = ?', whereArgs: [track.id]);
      return false;
    } else {
      final map = track.toDbMap();
      map['added_at'] = DateTime.now().millisecondsSinceEpoch;
      await db.insert(
        'favorites',
        map,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return true;
    }
  }

  // -------------------- Playlists --------------------

  Future<List<Playlist>> getPlaylists() async {
    final db = await _database;
    final rows = await db.rawQuery('''
      SELECT p.id, p.name, p.created_at, COUNT(pt.track_id) AS track_count
      FROM playlists p
      LEFT JOIN playlist_tracks pt ON pt.playlist_id = p.id
      GROUP BY p.id
      ORDER BY p.created_at DESC
    ''');
    return rows.map(Playlist.fromDbMap).toList(growable: false);
  }

  Future<int> createPlaylist(String name) async {
    final db = await _database;
    return db.insert('playlists', {
      'name': name.trim(),
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> deletePlaylist(int playlistId) async {
    final db = await _database;
    await db.delete('playlists', where: 'id = ?', whereArgs: [playlistId]);
  }

  Future<void> addTrackToPlaylist(int playlistId, Track track) async {
    final db = await _database;
    final map = track.toDbMap();
    map.remove('id');
    map['playlist_id'] = playlistId;
    map['track_id'] = track.id;
    map['added_at'] = DateTime.now().millisecondsSinceEpoch;
    await db.insert(
      'playlist_tracks',
      map,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> removeTrackFromPlaylist(int playlistId, String trackId) async {
    final db = await _database;
    await db.delete(
      'playlist_tracks',
      where: 'playlist_id = ? AND track_id = ?',
      whereArgs: [playlistId, trackId],
    );
  }

  Future<List<Track>> getPlaylistTracks(int playlistId) async {
    final db = await _database;
    final rows = await db.query(
      'playlist_tracks',
      where: 'playlist_id = ?',
      whereArgs: [playlistId],
      orderBy: 'added_at DESC',
    );
    return rows.map((row) {
      final normalized = Map<String, Object?>.from(row);
      normalized['id'] = row['track_id'];
      return Track.fromDbMap(normalized);
    }).toList(growable: false);
  }

  // -------------------- Search History --------------------

  Future<List<String>> getSearchHistory({int limit = 15}) async {
    final db = await _database;
    final rows = await db.query(
      'search_history',
      orderBy: 'searched_at DESC',
      limit: limit,
    );
    return rows.map((r) => r['query'] as String).toList(growable: false);
  }

  Future<void> saveSearchQuery(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    final db = await _database;
    await db.insert(
      'search_history',
      {
        'query': trimmed,
        'searched_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    // Keep only latest 20 entries
    await db.rawDelete('''
      DELETE FROM search_history
      WHERE query NOT IN (
        SELECT query FROM search_history ORDER BY searched_at DESC LIMIT 20
      )
    ''');
  }

  Future<void> clearSearchHistory() async {
    final db = await _database;
    await db.delete('search_history');
  }
}
