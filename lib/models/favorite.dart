/// Satu item favorit milik seorang pengguna (tabel SQLite `favorites`).
///
/// [type] berisi 'driver' atau 'circuit'; [refId] berisi driverId atau
/// circuitId dari API, sehingga satu tabel bisa menyimpan dua jenis favorit.
class Favorite {
  static const String typeDriver = 'driver';
  static const String typeCircuit = 'circuit';

  /// Null saat objek baru dibuat; diisi otomatis oleh SQLite (AUTOINCREMENT).
  final int? id;
  final String uid;
  final String type;
  final String refId;
  final String title;
  final String? subtitle;

  /// Waktu disimpan dalam format ISO 8601, mis. "2026-12-12T10:30:00.000".
  /// Format ISO bisa diurutkan sebagai teks, jadi ORDER BY created_at benar.
  final String createdAt;

  const Favorite({
    this.id,
    required this.uid,
    required this.type,
    required this.refId,
    required this.title,
    this.subtitle,
    required this.createdAt,
  });

  /// Objek → baris tabel. Kunci Map = nama kolom (snake_case).
  Map<String, dynamic> toMap() {
    return {
      // id tidak dikirim bila null, agar SQLite yang membuatkan nilainya.
      if (id != null) 'id': id,
      'uid': uid,
      'type': type,
      'ref_id': refId,
      'title': title,
      'subtitle': subtitle,
      'created_at': createdAt,
    };
  }

  /// Baris tabel → objek (hasil `db.query`).
  factory Favorite.fromMap(Map<String, dynamic> map) {
    return Favorite(
      id: map['id'] as int?,
      uid: map['uid'] as String? ?? '',
      type: map['type'] as String? ?? '',
      refId: map['ref_id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      subtitle: map['subtitle'] as String?,
      createdAt: map['created_at'] as String? ?? '',
    );
  }
}
