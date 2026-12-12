/// Isi `media.json` dari repo GitHub `gridlap-data`:
/// peta `driverId` → URL foto dan `circuitId` → URL gambar sirkuit.
class Media {
  final Map<String, String> drivers;
  final Map<String, String> circuits;

  const Media({required this.drivers, required this.circuits});

  /// Media kosong: dipakai bila media.json gagal diambil (semua gambar null).
  const Media.empty()
      : drivers = const {},
        circuits = const {};

  factory Media.fromJson(Map<String, dynamic> json) {
    return Media(
      drivers: _toStringMap(json['drivers']),
      circuits: _toStringMap(json['circuits']),
    );
  }

  /// Ubah `{"id": "url"}` menjadi `Map<String, String>`.
  /// Kunci yang hilang atau nilai yang bukan String diabaikan (tidak crash).
  static Map<String, String> _toStringMap(dynamic value) {
    final result = <String, String>{};
    if (value is Map) {
      value.forEach((key, url) {
        if (url is String && url.isNotEmpty) {
          result[key.toString()] = url;
        }
      });
    }
    return result;
  }
}
