import 'package:flutter/foundation.dart';

import '../models/note.dart';
import '../services/database_service.dart';

/// Menyimpan catatan pribadi pengguna untuk pembalap yang sedang dibuka.
///
/// Dipakai oleh widget NoteSection di halaman detail pembalap:
/// - `context.watch<NoteProvider>()` untuk menampilkan daftar catatan.
/// - `context.read<NoteProvider>().addNote(...)` / `.deleteNote(...)` untuk aksi.
///
/// Widget tidak pernah memanggil DatabaseService langsung; semua lewat sini.
class NoteProvider extends ChangeNotifier {
  final DatabaseService _db;

  // DatabaseService di-inject agar di test bisa memakai database in-memory.
  // uid tidak diisi di sini, tetapi lewat setUser() saat status login berubah.
  NoteProvider(this._db);

  /// Pemilik catatan = UID Firebase Auth pengguna yang login.
  /// null = belum login (daftar kosong, aksi diabaikan).
  String? _uid;
  String? get uid => _uid;

  /// driverId pembalap yang catatannya sedang dimuat/ditampilkan.
  String? _driverId;
  List<Note> _notes = [];
  bool _isLoading = false;

  /// Catatan pembalap yang sedang dibuka, terbaru di atas.
  /// Tidak bisa diubah dari luar.
  List<Note> get notes => List.unmodifiable(_notes);
  bool get isLoading => _isLoading;

  /// Dipanggil dari main() setiap status login berubah. Cukup kosongkan
  /// daftar; catatan dimuat lagi per pembalap saat halaman detail dibuka.
  void setUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    _driverId = null;
    _notes = [];
    notifyListeners();
  }

  /// Baca catatan milik [uid] untuk satu pembalap dari SQLite.
  Future<void> loadNotes(String driverId) async {
    final currentUid = _uid;
    if (currentUid == null) return; // belum login → tidak ada yang dibaca

    // Pindah ke pembalap lain → kosongkan dulu, agar catatan pembalap
    // sebelumnya tidak sempat muncul sekilas.
    if (_driverId != driverId) {
      _notes = [];
    }
    _driverId = driverId;
    _isLoading = true;
    notifyListeners(); // UI menampilkan loading

    try {
      final result = await _db.getNotes(currentUid, driverId);
      // Abaikan hasil lama bila pengguna sudah membuka pembalap lain
      // atau sudah berganti akun.
      if (_driverId == driverId && _uid == currentUid) {
        _notes = result;
      }
    } catch (e) {
      debugPrint('Gagal membaca catatan: $e');
    } finally {
      _isLoading = false;
      notifyListeners(); // UI menampilkan daftar / kosong
    }
  }

  /// Simpan catatan baru. Mengembalikan false bila teks kosong
  /// (tidak ada yang disimpan), true bila berhasil disimpan.
  /// Bila SQLite gagal, error diteruskan (rethrow) agar UI bisa memberi tahu.
  Future<bool> addNote(String driverId, String content) async {
    final currentUid = _uid;
    if (currentUid == null) return false; // belum login → tidak disimpan

    final text = content.trim();
    if (text.isEmpty) return false;

    final note = Note(
      uid: currentUid,
      driverId: driverId,
      content: text,
      createdAt: DateTime.now().toIso8601String(),
    );

    try {
      await _db.insertNote(note);
    } catch (e) {
      debugPrint('Gagal menyimpan catatan: $e');
      rethrow;
    }

    // Baca ulang dari SQLite: id catatan baru dibuat oleh database
    // (AUTOINCREMENT), dan id itu dibutuhkan untuk menghapus.
    await loadNotes(driverId);
    return true;
  }

  /// Tekan lama → konfirmasi → hapus satu catatan.
  Future<void> deleteNote(Note note) async {
    // 1) Hapus dari memori → UI langsung berubah.
    _notes.removeWhere((n) => n.id == note.id);
    notifyListeners();

    // 2) Hapus dari SQLite. Bila gagal, baca ulang agar memori = database.
    try {
      await _db.deleteNote(note.id!);
    } catch (e) {
      debugPrint('Gagal menghapus catatan: $e');
      await loadNotes(note.driverId);
    }
  }
}
