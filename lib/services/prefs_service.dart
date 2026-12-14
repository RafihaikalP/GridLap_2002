import 'package:shared_preferences/shared_preferences.dart';

/// Membaca & menyimpan pengaturan kecil (key–value) di SharedPreferences.
///
/// Setiap method memanggil `SharedPreferences.getInstance()`. Plugin sudah
/// menyimpan (cache) instance-nya, jadi panggilan berikutnya cepat. Dengan
/// begitu kelas ini tidak butuh constructor async.
///
/// Untuk test: panggil `SharedPreferences.setMockInitialValues({})` sebelum
/// memakai PrefsService, maka data disimpan di memori, bukan di HP.
class PrefsService {
  /// Mode gelap aktif atau tidak (bool).
  static const String keyDarkMode = 'dark_mode';

  /// Tampilan daftar pembalap: 'grid' atau 'list' (String).
  static const String keyViewMode = 'view_mode';

  /// Teks pencarian terakhir di tab Pembalap (String).
  static const String keyLastSearch = 'last_search';

  static const String _viewGrid = 'grid';
  static const String _viewList = 'list';

  /// Baca mode gelap. Bila belum pernah disimpan → false (mode terang).
  Future<bool> getDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(keyDarkMode) ?? false;
  }

  Future<void> setDarkMode(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyDarkMode, value);
  }

  /// Baca mode tampilan. Belum pernah disimpan / nilai tidak dikenal → 'grid'.
  Future<String> getViewMode() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(keyViewMode);
    if (value == _viewList) return _viewList;
    return _viewGrid;
  }

  Future<void> setViewMode(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyViewMode, value);
  }

  /// Baca teks pencarian terakhir. Belum pernah disimpan → '' (tanpa filter).
  Future<String> getLastSearch() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(keyLastSearch) ?? '';
  }

  Future<void> setLastSearch(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyLastSearch, value);
  }
}
