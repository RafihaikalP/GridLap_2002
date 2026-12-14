import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/cache_entry.dart';
import '../models/favorite.dart';
import '../models/note.dart';

/// Akses ke database SQLite lokal `gridlap.db` (favorit, catatan, dan cache
/// respons API untuk mode offline).
///
/// Singleton: seluruh aplikasi memakai satu objek yang sama lewat
/// `DatabaseService.instance`, sehingga database hanya dibuka sekali.
class DatabaseService {
  static const String dbName = 'gridlap.db';
  /// Versi 2: menambah tabel `api_cache` (lihat [upgradeTables]).
  static const int dbVersion = 2;

  static const String tableFavorites = 'favorites';
  static const String tableNotes = 'notes';
  static const String tableApiCache = 'api_cache';

  /// Satu-satunya objek DatabaseService di aplikasi.
  static final DatabaseService instance = DatabaseService._();

  /// Constructor privat: dari luar tidak bisa `DatabaseService()`.
  DatabaseService._();

  /// Khusus test: pakai database yang sudah dibuka (mis. in-memory dari
  /// sqflite_common_ffi), jadi test tidak menyentuh file di HP.
  DatabaseService.forTest(Database db) : _database = db;

  Database? _database;

  /// Buka database saat pertama kali dibutuhkan (lazy), lalu simpan.
  Future<Database> get database async {
    final db = _database;
    if (db != null) return db;
    final opened = await _openDb();
    _database = opened;
    return opened;
  }

  Future<Database> _openDb() async {
    // Folder database bawaan platform + nama file → path lengkap.
    final dbPath = join(await getDatabasesPath(), dbName);
    return openDatabase(
      dbPath,
      version: dbVersion,
      onCreate: createTables, // instalasi baru: file belum ada
      onUpgrade: upgradeTables, // pengguna lama: file versi 1 sudah ada
    );
  }

  /// Dijalankan sekali saat file database belum ada (instalasi baru).
  /// Langsung membuat SEMUA tabel versi terbaru (favorites, notes, api_cache).
  /// Public agar test bisa membuat tabel yang sama di database in-memory.
  static Future<void> createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE favorites (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        uid TEXT NOT NULL,
        type TEXT NOT NULL,
        ref_id TEXT NOT NULL,
        title TEXT NOT NULL,
        subtitle TEXT,
        created_at TEXT NOT NULL,
        UNIQUE(uid, type, ref_id)
      )
    ''');
    await db.execute('''
      CREATE TABLE notes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        uid TEXT NOT NULL,
        driver_id TEXT NOT NULL,
        content TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    await _createApiCacheTable(db);
  }

  /// Dijalankan saat file database lama (versi lebih kecil) dibuka oleh
  /// aplikasi baru. `onCreate` TIDAK jalan lagi untuk file yang sudah ada,
  /// jadi tabel baru harus dibuat di sini. Tabel favorites & notes tidak
  /// disentuh → favorit dan catatan pengguna lama tetap aman.
  static Future<void> upgradeTables(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await _createApiCacheTable(db); // versi 1 → 2: tambah api_cache
    }
  }

  /// Satu baris per key; kolom `json` berisi respons API mentah.
  static Future<void> _createApiCacheTable(Database db) async {
    await db.execute('''
      CREATE TABLE api_cache (
        key TEXT PRIMARY KEY,
        json TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  // ---------------------------------------------------------------------------
  // Favorit
  // ---------------------------------------------------------------------------

  /// Simpan favorit. Bila (uid, type, ref_id) sudah ada, UNIQUE menolak baris
  /// kedua; `ConflictAlgorithm.ignore` membuat penolakan itu diam-diam
  /// (tidak crash) dan mengembalikan 0. Dipilih `ignore`, bukan `replace`,
  /// karena `replace` menghapus baris lama lalu membuat baris baru (id dan
  /// created_at berubah) — tidak perlu untuk favorit yang isinya sama.
  Future<int> insertFavorite(Favorite favorite) async {
    final db = await database;
    return db.insert(
      tableFavorites,
      favorite.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  /// Daftar favorit milik [uid], terbaru di atas. Isi [type] ('driver' /
  /// 'circuit') untuk menyaring satu jenis saja.
  Future<List<Favorite>> getFavorites(String uid, {String? type}) async {
    final db = await database;
    final rows = type == null
        ? await db.query(
            tableFavorites,
            where: 'uid = ?',
            whereArgs: [uid],
            orderBy: 'created_at DESC',
          )
        : await db.query(
            tableFavorites,
            where: 'uid = ? AND type = ?',
            whereArgs: [uid, type],
            orderBy: 'created_at DESC',
          );
    return rows.map((row) => Favorite.fromMap(row)).toList();
  }

  /// Hapus favorit berdasarkan (uid, type, refId) — cocok untuk tombol
  /// toggle di halaman detail yang hanya tahu driverId/circuitId, dan juga
  /// untuk swipe-to-delete (Favorite sudah membawa ketiga nilai ini).
  /// Mengembalikan jumlah baris yang terhapus (0 atau 1).
  Future<int> deleteFavorite(String uid, String type, String refId) async {
    final db = await database;
    return db.delete(
      tableFavorites,
      where: 'uid = ? AND type = ? AND ref_id = ?',
      whereArgs: [uid, type, refId],
    );
  }

  /// true bila item ini sudah difavoritkan oleh [uid].
  Future<bool> isFavorite(String uid, String type, String refId) async {
    final db = await database;
    final rows = await db.query(
      tableFavorites,
      columns: ['id'],
      where: 'uid = ? AND type = ? AND ref_id = ?',
      whereArgs: [uid, type, refId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  // ---------------------------------------------------------------------------
  // Catatan
  // ---------------------------------------------------------------------------

  /// Simpan catatan baru; mengembalikan id baris yang dibuat SQLite.
  Future<int> insertNote(Note note) async {
    final db = await database;
    return db.insert(tableNotes, note.toMap());
  }

  /// Catatan milik [uid] untuk satu pembalap, terbaru di atas.
  Future<List<Note>> getNotes(String uid, String driverId) async {
    final db = await database;
    final rows = await db.query(
      tableNotes,
      where: 'uid = ? AND driver_id = ?',
      whereArgs: [uid, driverId],
      orderBy: 'created_at DESC',
    );
    return rows.map((row) => Note.fromMap(row)).toList();
  }

  /// Hapus satu catatan berdasarkan id-nya (didapat dari getNotes).
  Future<int> deleteNote(int id) async {
    final db = await database;
    return db.delete(tableNotes, where: 'id = ?', whereArgs: [id]);
  }

  // ---------------------------------------------------------------------------
  // Cache API (mode offline)
  // ---------------------------------------------------------------------------

  /// Simpan respons JSON terbaru untuk [key]. `key` adalah PRIMARY KEY dan
  /// dipakai `ConflictAlgorithm.replace`: bila key sudah ada, baris lama
  /// dihapus lalu diganti baris baru. Jadi selalu hanya ada SATU baris per
  /// key dan isinya adalah data terbaru (berbeda dengan favorit yang memakai
  /// `ignore`, karena di sini data lama memang harus ditimpa).
  Future<void> saveCache(String key, String json) async {
    final db = await database;
    final entry = CacheEntry(key: key, json: json, updatedAt: DateTime.now());
    await db.insert(
      tableApiCache,
      entry.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Ambil cache untuk [key]; null bila belum pernah disimpan.
  Future<CacheEntry?> getCache(String key) async {
    final db = await database;
    final rows = await db.query(
      tableApiCache,
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CacheEntry.fromMap(rows.first);
  }
}
