import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/driver_standing.dart';
import '../services/api_service.dart';
import '../services/database_service.dart';
import '../services/prefs_service.dart';

/// Menyimpan state klasemen pembalap: loading, data, kosong, error, atau
/// data offline (dari cache SQLite). Juga menyimpan teks pencarian
/// (bonus: search dengan debounce).
class StandingsProvider extends ChangeNotifier {
  /// Key baris klasemen di tabel `api_cache`.
  static const String cacheKey = 'driver_standings_2026';

  /// Jeda debounce: filter baru diterapkan setelah pengguna berhenti
  /// mengetik selama 400 ms.
  static const Duration searchDebounce = Duration(milliseconds: 400);

  final ApiService _api;
  final DatabaseService _db;

  /// Opsional: null → teks pencarian tidak disimpan (dipakai di test lama).
  final PrefsService? prefs;

  // ApiService & DatabaseService di-inject agar di test bisa diganti palsu.
  StandingsProvider(this._api, this._db, {this.prefs});

  bool _isLoading = false;
  List<DriverStanding> _items = [];
  String? _errorMessage;
  bool _loaded = false; // true jika data pernah berhasil diambil dari API

  bool _isOffline = false;
  DateTime? _cachedAt;
  String? _offlineReason;

  String _query = ''; // teks filter yang sedang diterapkan
  Timer? _debounce; // Timer debounce yang sedang berjalan (bila ada)

  bool get isLoading => _isLoading;
  List<DriverStanding> get items => List.unmodifiable(_items);
  String? get errorMessage => _errorMessage;
  bool get isEmpty => _items.isEmpty;

  /// true = API gagal, yang tampil adalah data cache (banner "Mode offline").
  bool get isOffline => _isOffline;

  /// Kapan data cache yang sedang tampil disimpan.
  DateTime? get cachedAt => _cachedAt;

  /// Pesan error asli dari API saat mode offline (untuk banner).
  String? get offlineReason => _offlineReason;

  /// Teks pencarian yang sedang diterapkan (sudah melewati debounce).
  String get query => _query;

  /// [items] yang cocok dengan [query] (nama, tim, atau kebangsaan; tidak
  /// peka huruf besar/kecil). Query kosong → semua item.
  ///
  /// Dihitung langsung di getter: datanya hanya ~20 pembalap dan filternya
  /// fungsi murni, jadi murah dan tidak perlu disimpan di variabel terpisah
  /// (tidak ada risiko hasil filter "basi" saat [items] berubah).
  /// [items] sendiri tetap berisi SEMUA data (dipakai untuk logika
  /// loading/error/kosong di HomePage).
  List<DriverStanding> get filteredItems {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return List.unmodifiable(_items);
    return List.unmodifiable(_items.where((d) =>
        d.fullName.toLowerCase().contains(q) ||
        d.constructorName.toLowerCase().contains(q) ||
        d.nationality.toLowerCase().contains(q)));
  }

  /// Dipanggil setiap kali teks di kolom pencarian berubah (debounce).
  ///
  /// Setiap ketikan membatalkan Timer lama dan memulai Timer 400 ms baru.
  /// Jadi filter baru diterapkan hanya setelah pengguna berhenti mengetik
  /// 400 ms. Penyimpanan ke SharedPreferences juga ada DI DALAM callback
  /// Timer, sehingga yang ditulis hanya teks akhir, bukan setiap ketikan.
  void setQuery(String text) {
    _debounce?.cancel();
    _debounce = Timer(searchDebounce, () {
      _query = text;
      notifyListeners();
      _saveQuery();
    });
  }

  /// Tombol hapus (X): langsung, tanpa debounce.
  void clearQuery() {
    _debounce?.cancel();
    _query = '';
    notifyListeners();
    _saveQuery();
  }

  /// Dipanggil di main() sebelum runApp: isi [query] dengan teks pencarian
  /// terakhir yang tersimpan (tanpa debounce).
  Future<void> restoreLastSearch() async {
    final p = prefs; // variabel lokal agar Dart tahu nilainya tidak null
    if (p == null) return;
    try {
      _query = await p.getLastSearch();
    } catch (_) {
      _query = ''; // gagal baca → mulai tanpa filter
    }
    notifyListeners();
  }

  /// Simpan [query] ke SharedPreferences. Gagal menyimpan diabaikan karena
  /// filter di layar sudah berjalan; ini hanya pelengkap.
  Future<void> _saveQuery() async {
    try {
      await prefs?.setLastSearch(_query);
    } catch (_) {
      // abaikan
    }
  }

  /// Timer dibatalkan agar callback-nya tidak memanggil notifyListeners()
  /// pada provider yang sudah dibuang (itu error di Flutter).
  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  /// Ambil data dari API. Tidak mengambil ulang bila data sudah ada
  /// (menghemat kuota API publik), kecuali [force] = true.
  Future<void> load({bool force = false}) async {
    if (_isLoading) return; // sedang mengambil data, jangan dobel
    if (_loaded && !force) return; // data sudah ada

    _isLoading = true;
    _errorMessage = null;
    notifyListeners(); // UI menampilkan loading

    try {
      // 1. Ambil JSON mentah, 2. ubah jadi objek, 3. simpan ke cache.
      final data = await _api.fetchDriverStandingsJson();
      _items = await _api.parseDriverStandings(data);
      _loaded = true;
      _isOffline = false; // online lagi → banner hilang
      _cachedAt = null;
      _offlineReason = null;
      await _saveCache(data);
    } on ApiException catch (e) {
      // Jaringan/server gagal → coba tampilkan data terakhir dari SQLite.
      final fromCache = await _loadFromCache(e.message);
      if (!fromCache) {
        // Tidak ada cache → sama seperti sebelumnya: ErrorView + "Coba lagi".
        _isOffline = false;
        _errorMessage = e.message;
      }
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan. Coba lagi.';
    } finally {
      _isLoading = false;
      notifyListeners(); // UI menampilkan data / kosong / error / offline
    }
  }

  /// Dipanggil tombol "Coba lagi": selalu ambil data baru.
  Future<void> retry() => load(force: true);

  /// Simpan respons mentah sebagai teks. Gagal menyimpan cache tidak boleh
  /// membuat layar error, karena data dari API sudah berhasil tampil.
  Future<void> _saveCache(Map<String, dynamic> data) async {
    try {
      await _db.saveCache(cacheKey, jsonEncode(data));
    } catch (_) {
      // abaikan: cache hanya pelengkap
    }
  }

  /// Isi [_items] dari cache. Mengembalikan true bila berhasil.
  /// JSON cache diparse dengan method yang sama seperti data dari API.
  Future<bool> _loadFromCache(String reason) async {
    try {
      final entry = await _db.getCache(cacheKey);
      if (entry == null) return false; // belum pernah online
      final data = jsonDecode(entry.json) as Map<String, dynamic>;
      _items = await _api.parseDriverStandings(data);
      _isOffline = true;
      _cachedAt = entry.updatedAt;
      _offlineReason = reason;
      _errorMessage = null; // null → HomePage menampilkan daftar, bukan ErrorView
      // _loaded tetap false: load() berikutnya (mis. tab dibuka lagi) akan
      // mencoba API lagi, bukan puas dengan data cache.
      return true;
    } catch (_) {
      return false; // cache rusak/gagal dibaca → error biasa
    }
  }
}
