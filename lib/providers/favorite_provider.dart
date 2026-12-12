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

  // DatabaseService di-inject agar di test bisa memakai database in-memory.
  // uid tidak diisi di sini, tetapi lewat setUser() saat status login berubah.
  FavoriteProvider(this._db);

  /// Pemilik favorit = UID Firebase Auth pengguna yang login.
  /// null = belum login (daftar kosong, aksi diabaikan).
  String? _uid;
  String? get uid => _uid;

  List<Favorite> _favorites = [];
  bool _isLoading = false;

  /// Daftar favorit, terbaru di atas. Tidak bisa diubah dari luar.
  List<Favorite> get favorites => List.unmodifiable(_favorites);
  bool get isLoading => _isLoading;

  /// Dipanggil dari main() setiap status login berubah.
  /// Login → uid baru → daftar lama dibuang lalu favorit milik uid itu dimuat.
  /// Logout (null) → daftar dikosongkan, sehingga akun lain di HP yang sama
  /// tidak melihat favorit akun sebelumnya.
  void setUser(String? uid) {
    if (uid == _uid) return; // pengguna sama, tidak perlu apa-apa
    _uid = uid;
    _favorites = [];
    notifyListeners();
    if (uid != null) load();
  }

  /// Baca semua favorit milik [uid] dari SQLite.
  Future<void> load() async {
    final currentUid = _uid;
    if (currentUid == null) return; // belum login → tidak ada yang dibaca

    _isLoading = true;
    notifyListeners(); // UI menampilkan loading

    try {
      final result = await _db.getFavorites(currentUid);
      // Abaikan hasil lama bila pengguna sudah berganti selama menunggu.
      if (_uid == currentUid) _favorites = result;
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
    final currentUid = _uid;
    if (currentUid == null) return; // belum login → abaikan

    if (isFavorite(type, refId)) {
      // 1) Hapus dari memori → UI langsung berubah.
      _favorites.removeWhere((f) => f.type == type && f.refId == refId);
      notifyListeners();
      // 2) Hapus dari SQLite.
      await _writeToDb(() => _db.deleteFavorite(currentUid, type, refId));
    } else {
      final favorite = Favorite(
        uid: currentUid,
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
    final currentUid = _uid;
    if (currentUid == null) return; // belum login → abaikan

    // Dibuang dari memori SEBELUM menunggu database, agar Dismissible
    // langsung hilang dari daftar pada build berikutnya.
    _favorites.removeWhere(
      (f) => f.type == favorite.type && f.refId == favorite.refId,
    );
    notifyListeners();
    await _writeToDb(
      () => _db.deleteFavorite(currentUid, favorite.type, favorite.refId),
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
