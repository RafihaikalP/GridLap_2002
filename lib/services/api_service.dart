import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/circuit.dart';
import '../models/driver_standing.dart';
import '../models/media.dart';

/// Error yang pesannya sudah ramah pengguna (bahasa Indonesia).
class ApiException implements Exception {
  final String message;
  const ApiException(this.message);

  @override
  String toString() => message;
}

class ApiService {
  static const String baseUrl = 'https://api.jolpi.ca/ergast/f1/2026';
  static const String mediaUrl =
      'https://raw.githubusercontent.com/RafihaikalP/gridlap-data/main/media.json';
  static const Duration timeout = Duration(seconds: 10);

  final http.Client _client;

  /// media.json yang sudah berhasil diambil; null = belum ada / gagal.
  /// Disimpan agar klasemen dan sirkuit tidak mengunduhnya dua kali.
  Media? _media;

  // Client bisa di-inject; di test diganti MockClient.
  ApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<List<DriverStanding>> fetchDriverStandings() async {
    final data = await fetchDriverStandingsJson();
    return parseDriverStandings(data);
  }

  /// Respons mentah klasemen (Map hasil jsonDecode). Dipisah dari parsing
  /// agar StandingsProvider bisa menyimpan JSON ini ke cache SQLite.
  /// Bila gagal, ApiException naik ke provider (cache / ErrorView).
  Future<Map<String, dynamic>> fetchDriverStandingsJson() {
    return _getJson('$baseUrl/driverStandings.json');
  }

  /// JSON klasemen → daftar DriverStanding + foto dari media.json.
  /// Dipakai untuk data dari API MAUPUN dari cache offline, jadi keduanya
  /// melewati jalur parsing yang sama persis.
  Future<List<DriverStanding>> parseDriverStandings(
    Map<String, dynamic> data,
  ) async {
    final lists = data['MRData']?['StandingsTable']?['StandingsLists'] as List<dynamic>? ?? [];
    if (lists.isEmpty) return []; // awal musim: belum ada klasemen
    final items = lists[0]['DriverStandings'] as List<dynamic>? ?? [];
    final standings = items.map((e) => DriverStanding.fromJson(e as Map<String, dynamic>)).toList();

    // Tempelkan foto: driverId → URL. Bila tidak ada di map → null (fallback inisial).
    final media = await _mediaOrEmpty();
    return standings.map((d) => d.withImageUrl(media.drivers[d.driverId])).toList();
  }

  Future<List<Circuit>> fetchCircuits() async {
    final data = await _getJson('$baseUrl/circuits.json');
    final items = data['MRData']?['CircuitTable']?['Circuits'] as List<dynamic>? ?? [];
    final circuits = items.map((e) => Circuit.fromJson(e as Map<String, dynamic>)).toList();

    final media = await _mediaOrEmpty();
    return circuits.map((c) => c.withImageUrl(media.circuits[c.circuitId])).toList();
  }

  /// Ambil media.json (peta id → URL gambar). Melempar ApiException bila gagal.
  Future<Media> fetchMedia() async {
    final data = await _getJson(mediaUrl);
    return Media.fromJson(data);
  }

  /// Gambar hanya pelengkap: bila media.json gagal (offline, 404, timeout,
  /// JSON rusak) daftar tetap tampil tanpa gambar. Hasil sukses disimpan di
  /// [_media]; bila gagal tidak disimpan, jadi load berikutnya mencoba lagi.
  Future<Media> _mediaOrEmpty() async {
    final cached = _media;
    if (cached != null) return cached;
    try {
      final media = await fetchMedia();
      _media = media;
      return media;
    } catch (_) {
      return const Media.empty();
    }
  }

  /// Satu tempat untuk GET + timeout + cek statusCode + terjemahan error.
  /// [url] adalah URL lengkap (Jolpica atau media.json).
  Future<Map<String, dynamic>> _getJson(String url) async {
    try {
      final response = await _client.get(Uri.parse(url)).timeout(timeout);
      if (response.statusCode != 200) {
        throw ApiException('Server sedang bermasalah (kode ${response.statusCode}). Coba lagi nanti.');
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const ApiException('Data dari server tidak bisa dibaca.');
      }
      return decoded;
    } on SocketException {
      throw const ApiException('Tidak ada koneksi internet. Periksa jaringan lalu coba lagi.');
    } on http.ClientException {
      throw const ApiException('Gagal terhubung ke server. Periksa jaringan lalu coba lagi.');
    } on TimeoutException {
      throw const ApiException('Server terlalu lama merespons. Coba lagi.');
    } on FormatException {
      throw const ApiException('Data dari server tidak bisa dibaca.');
    }
  }
}
