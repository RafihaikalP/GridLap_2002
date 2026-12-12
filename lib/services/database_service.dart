import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/favorite.dart';
import '../models/note.dart';

/// UID sementara sampai Firebase Auth dipasang. Nanti diganti
/// `FirebaseAuth.instance.currentUser!.uid` agar data tiap akun terpisah.
const String kGuestUid = 'guest';

/// Akses ke database SQLite lokal `gridlap.db` (favorit & catatan).
///
/// Singleton: seluruh aplikasi memakai satu objek yang sama lewat
/// `DatabaseService.instance`, sehingga database hanya dibuka sekali.
class DatabaseService {
  static const String dbName = 'gridlap.db';
  static const int dbVersion = 1;

  static const String tableFavorites = 'favorites';
  static const String tableNotes = 'notes';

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
    return openDatabase(dbPath, version: dbVersion, onCreate: createTables);
  }

  /// Dijalankan sekali saat file database belum ada (versi 1).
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
}
