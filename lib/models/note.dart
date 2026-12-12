/// Catatan pribadi pengguna tentang seorang pembalap (tabel SQLite `notes`).
class Note {
  /// Null saat objek baru dibuat; diisi otomatis oleh SQLite (AUTOINCREMENT).
  final int? id;
  final String uid;
  final String driverId;
  final String content;

  /// Waktu dibuat dalam format ISO 8601 (bisa diurutkan sebagai teks).
  final String createdAt;

  const Note({
    this.id,
    required this.uid,
    required this.driverId,
    required this.content,
    required this.createdAt,
  });

  /// Objek → baris tabel. Kunci Map = nama kolom (snake_case).
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'uid': uid,
      'driver_id': driverId,
      'content': content,
      'created_at': createdAt,
    };
  }

  /// Baris tabel → objek (hasil `db.query`).
  factory Note.fromMap(Map<String, dynamic> map) {
    return Note(
      id: map['id'] as int?,
      uid: map['uid'] as String? ?? '',
      driverId: map['driver_id'] as String? ?? '',
      content: map['content'] as String? ?? '',
      createdAt: map['created_at'] as String? ?? '',
    );
  }
}
