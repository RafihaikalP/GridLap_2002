import 'package:flutter_test/flutter_test.dart';
import 'package:gridlap_2002/models/cache_entry.dart';
import 'package:gridlap_2002/models/favorite.dart';
import 'package:gridlap_2002/models/note.dart';
import 'package:gridlap_2002/providers/favorite_provider.dart';
import 'package:gridlap_2002/services/database_service.dart';
import 'package:sqflite/sqflite.dart';

/// Pengganti DatabaseService untuk test: data disimpan di List di memori,
/// jadi tidak ada file SQLite yang dibuat.
class FakeDatabaseService implements DatabaseService {
  final List<Favorite> rows = [];

  @override
  Future<int> insertFavorite(Favorite favorite) async {
    // Meniru UNIQUE(uid, type, ref_id) + ConflictAlgorithm.ignore.
    final exists = rows.any((f) =>
        f.uid == favorite.uid &&
        f.type == favorite.type &&
        f.refId == favorite.refId);
    if (exists) return 0;
    rows.add(favorite);
    return rows.length;
  }

  @override
  Future<List<Favorite>> getFavorites(String uid, {String? type}) async {
    return rows
        .where((f) => f.uid == uid && (type == null || f.type == type))
        .toList()
        .reversed // terbaru di atas
        .toList();
  }

  @override
  Future<int> deleteFavorite(String uid, String type, String refId) async {
    final before = rows.length;
    rows.removeWhere((f) => f.uid == uid && f.type == type && f.refId == refId);
    return before - rows.length;
  }

  @override
  Future<bool> isFavorite(String uid, String type, String refId) async {
    return rows.any((f) => f.uid == uid && f.type == type && f.refId == refId);
  }

  /// Tabel api_cache palsu: key → baris. Map otomatis "replace" bila key
  /// sama, persis seperti PRIMARY KEY + ConflictAlgorithm.replace.
  final Map<String, CacheEntry> cache = {};

  @override
  Future<void> saveCache(String key, String json) async {
    cache[key] = CacheEntry(key: key, json: json, updatedAt: DateTime.now());
  }

  @override
  Future<CacheEntry?> getCache(String key) async => cache[key];

  // Bagian di bawah tidak dipakai FavoriteProvider.
  @override
  Future<Database> get database => throw UnimplementedError();

  @override
  Future<int> insertNote(Note note) => throw UnimplementedError();

  @override
  Future<List<Note>> getNotes(String uid, String driverId) =>
      throw UnimplementedError();

  @override
  Future<int> deleteNote(int id) => throw UnimplementedError();
}

void main() {
  late FakeDatabaseService db;
  late FavoriteProvider provider;

  setUp(() async {
    db = FakeDatabaseService();
    provider = FavoriteProvider(db);
  });

  /// setUser memanggil load() tanpa await; tunggu sampai selesai.
  Future<void> login(String? uid) async {
    provider.setUser(uid);
    await pumpEventQueue();
  }

  Future<void> toggleAntonelli() {
    return provider.toggle(
      type: Favorite.typeDriver,
      refId: 'antonelli',
      title: 'Andrea Kimi Antonelli',
      subtitle: 'Mercedes',
    );
  }

  group('FavoriteProvider', () {
    test('toggle menambah lalu menghapus favorit (memori + DB)', () async {
      await login('u1');

      await toggleAntonelli();
      expect(provider.isFavorite(Favorite.typeDriver, 'antonelli'), isTrue);
      expect(provider.favorites.length, 1);
      expect(db.rows.length, 1);
      expect(db.rows.first.uid, 'u1');

      await toggleAntonelli();
      expect(provider.isFavorite(Favorite.typeDriver, 'antonelli'), isFalse);
      expect(provider.favorites, isEmpty);
      expect(db.rows, isEmpty);
    });

    test('toggle memanggil notifyListeners', () async {
      await login('u1');
      var count = 0;
      provider.addListener(() => count++);

      await toggleAntonelli(); // tambah
      expect(count, 1);

      await toggleAntonelli(); // hapus
      expect(count, 2);
    });

    test('remove menghapus favorit dari daftar dan dari DB', () async {
      await login('u1');
      await toggleAntonelli();
      final fav = provider.favorites.first;

      await provider.remove(fav);

      expect(provider.favorites, isEmpty);
      expect(db.rows, isEmpty);
    });

    test('favorit tiap pengguna terpisah (u1 vs u2)', () async {
      await login('u1');
      await toggleAntonelli();

      await login('u2');
      expect(provider.favorites, isEmpty);

      await login('u1');
      expect(provider.favorites.length, 1);
      expect(provider.favorites.first.refId, 'antonelli');
    });

    test('belum login (uid null) → toggle tidak melakukan apa-apa', () async {
      await login(null);

      await toggleAntonelli();

      expect(provider.favorites, isEmpty);
      expect(db.rows, isEmpty);
    });
  });
}
