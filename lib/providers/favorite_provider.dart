import 'package:flutter/foundation.dart';

import '../models/favorite.dart';
import '../services/database_service.dart';

/// Menyimpan daftar favorit (pembalap & sirkuit) milik satu pengguna.
///
/// Dipakai di beberapa halaman sekaligus (Home, Detail, Favorit):
/// - `context.watch<FavoriteProvider>()` untuk tampilan (ikon hati, daftar).
/// - `context.read<FavoriteProvider>().toggle(...)` / `.remove(...)` untuk aksi.
///
/// Pola: daftar di memori (`_favorites`) diubah DULU lalu `notifyListeners()`,
/// baru kemudian ditulis ke SQLite. Hasilnya UI langsung berubah tanpa
/// menunggu database, dan item yang di-swipe (Dismissible) langsung hilang
/// dari daftar sehingga tidak muncul error "dismissed Dismissible is still
/// part of the tree". Jika penulisan ke database gagal, daftar dibaca ulang
/// dari SQLite (`load()`) agar memori kembali sama dengan isi database.
class FavoriteProvider extends ChangeNotifier {
  final DatabaseService _db;

  /// Pemilik favorit. Sementara 'guest'; nanti diisi UID Firebase Auth.
  final String uid;

  // DatabaseService di-inject agar di test bisa memakai database in-memory.
  FavoriteProvider(this._db, {this.uid = kGuestUid});

  List<Favorite> _favorites = [];
  bool _isLoading = false;

  /// Daftar favorit, terbaru di atas. Tidak bisa diubah dari luar.
  List<Favorite> get favorites => List.unmodifiable(_favorites);
  bool get isLoading => _isLoading;

  /// Baca semua favorit milik [uid] dari SQLite.
  Future<void> load() async {
    _isLoading = true;
    notifyListeners(); // UI menampilkan loading

    try {
      _favorites = await _db.getFavorites(uid);
    } catch (e) {
      debugPrint('Gagal membaca favorit: $e');
    } finally {
      _isLoading = false;
      notifyListeners(); // UI menampilkan daftar / kosong
    }
  }

  /// true bila item sudah difavoritkan. Sinkron (tanpa await) karena hanya
  /// memeriksa daftar di memori, jadi aman dipanggil di dalam `build`.
  bool isFavorite(String type, String refId) {
    return _favorites.any((f) => f.type == type && f.refId == refId);
  }

  /// Tombol hati: bila sudah favorit → hapus, bila belum → tambah.
  Future<void> toggle({
    required String type,
    required String refId,
    required String title,
    String? subtitle,
  }) async {
    if (isFavorite(type, refId)) {
      // 1) Hapus dari memori → UI langsung berubah.
      _favorites.removeWhere((f) => f.type == type && f.refId == refId);
      notifyListeners();
      // 2) Hapus dari SQLite.
      await _writeToDb(() => _db.deleteFavorite(uid, type, refId));
    } else {
      final favorite = Favorite(
        uid: uid,
        type: type,
        refId: refId,
        title: title,
        subtitle: subtitle,
        createdAt: DateTime.now().toIso8601String(),
      );
      // 1) Tambah di urutan paling atas (terbaru) → UI langsung berubah.
      _favorites.insert(0, favorite);
      notifyListeners();
      // 2) Simpan ke SQLite.
      await _writeToDb(() => _db.insertFavorite(favorite));
    }
  }

  /// Swipe-to-delete di halaman Favorit.
  Future<void> remove(Favorite favorite) async {
    // Dibuang dari memori SEBELUM menunggu database, agar Dismissible
    // langsung hilang dari daftar pada build berikutnya.
    _favorites.removeWhere(
      (f) => f.type == favorite.type && f.refId == favorite.refId,
    );
    notifyListeners();
    await _writeToDb(
      () => _db.deleteFavorite(uid, favorite.type, favorite.refId),
    );
  }

  /// Jalankan satu operasi tulis ke database. Bila gagal, catat errornya lalu
  /// baca ulang dari SQLite supaya isi memori sama lagi dengan database.
  Future<void> _writeToDb(Future<int> Function() action) async {
    try {
      await action();
    } catch (e) {
      debugPrint('Gagal menyimpan favorit: $e');
      await load();
    }
  }
}
