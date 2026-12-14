/// Satu baris tabel SQLite `api_cache`: respons JSON terakhir yang berhasil
/// diambil dari API, disimpan sebagai teks agar bisa dibaca saat offline.
class CacheEntry {
  /// Nama data yang disimpan, mis. `'driver_standings_2026'`.
  final String key;

  /// Isi respons API apa adanya (hasil `jsonEncode`).
  final String json;

  /// Kapan cache terakhir disimpan (ditampilkan di banner "Mode offline").
  final DateTime updatedAt;

  const CacheEntry({
    required this.key,
    required this.json,
    required this.updatedAt,
  });

  /// Objek → baris tabel. Waktu disimpan sebagai teks ISO 8601.
  Map<String, dynamic> toMap() {
    return {
      'key': key,
      'json': json,
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /// Baris tabel → objek (hasil `db.query`).
  factory CacheEntry.fromMap(Map<String, dynamic> map) {
    return CacheEntry(
      key: map['key'] as String? ?? '',
      json: map['json'] as String? ?? '',
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}
