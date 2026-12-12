import 'package:flutter/foundation.dart';

import '../services/prefs_service.dart';

/// Menyimpan pengaturan aplikasi: mode gelap & mode tampilan (grid/list).
///
/// - `context.watch<SettingsProvider>()` untuk tampilan (MyApp → themeMode,
///   HomePage → grid/list).
/// - `context.read<SettingsProvider>().setDarkMode(...)` untuk aksi (switch).
///
/// Pola sama dengan FavoriteProvider: nilai di memori diubah DULU lalu
/// `notifyListeners()` (UI langsung berubah), baru disimpan ke
/// SharedPreferences lewat PrefsService.
class SettingsProvider extends ChangeNotifier {
  static const String viewGrid = 'grid';
  static const String viewList = 'list';

  final PrefsService _prefs;

  // PrefsService di-inject agar mudah diganti saat test.
  SettingsProvider(this._prefs);

  bool _isDarkMode = false;
  String _viewMode = viewGrid;

  bool get isDarkMode => _isDarkMode;
  String get viewMode => _viewMode;
  bool get isGrid => _viewMode == viewGrid;

  /// Baca kedua pengaturan dari SharedPreferences. Dipanggil sekali di
  /// `main()` sebelum `runApp` agar aplikasi langsung tampil dengan tema
  /// yang tersimpan.
  Future<void> load() async {
    try {
      _isDarkMode = await _prefs.getDarkMode();
      _viewMode = await _prefs.getViewMode();
    } catch (e) {
      // Gagal baca → tetap pakai nilai default (terang, grid).
      debugPrint('Gagal membaca pengaturan: $e');
    }
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    // 1) Ubah memori → MaterialApp langsung ganti tema.
    _isDarkMode = value;
    notifyListeners();
    // 2) Simpan ke SharedPreferences.
    try {
      await _prefs.setDarkMode(value);
    } catch (e) {
      debugPrint('Gagal menyimpan mode gelap: $e');
    }
  }

  Future<void> setViewMode(String value) async {
    // Nilai tidak dikenal dianggap 'grid' (sama seperti PrefsService).
    final mode = value == viewList ? viewList : viewGrid;
    _viewMode = mode;
    notifyListeners();
    try {
      await _prefs.setViewMode(mode);
    } catch (e) {
      debugPrint('Gagal menyimpan mode tampilan: $e');
    }
  }
}
