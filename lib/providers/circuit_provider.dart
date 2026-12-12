import 'package:flutter/foundation.dart';

import '../models/circuit.dart';
import '../services/api_service.dart';

/// Menyimpan state daftar sirkuit: loading, data, kosong, atau error.
class CircuitProvider extends ChangeNotifier {
  final ApiService _api;

  // ApiService di-inject agar di test bisa diganti versi palsu.
  CircuitProvider(this._api);

  bool _isLoading = false;
  List<Circuit> _items = [];
  String? _errorMessage;
  bool _loaded = false; // true jika data pernah berhasil diambil

  bool get isLoading => _isLoading;
  List<Circuit> get items => List.unmodifiable(_items);
  String? get errorMessage => _errorMessage;
  bool get isEmpty => _items.isEmpty;

  /// Ambil data dari API. Tidak mengambil ulang bila data sudah ada
  /// (menghemat kuota API publik), kecuali [force] = true.
  Future<void> load({bool force = false}) async {
    if (_isLoading) return; // sedang mengambil data, jangan dobel
    if (_loaded && !force) return; // data sudah ada

    _isLoading = true;
    _errorMessage = null;
    notifyListeners(); // UI menampilkan loading

    try {
      _items = await _api.fetchCircuits();
      _loaded = true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan. Coba lagi.';
    } finally {
      _isLoading = false;
      notifyListeners(); // UI menampilkan data / kosong / error
    }
  }

  /// Dipanggil tombol "Coba lagi": selalu ambil data baru.
  Future<void> retry() => load(force: true);
}
