/// Satu baris klasemen pembalap dari Jolpica (Ergast) API.
class DriverStanding {
  final int position;
  final double points;
  final int wins;
  final String driverId;

  /// Nullable karena pembalap lama (sebelum 2014) tidak punya nomor permanen.
  final int? permanentNumber;
  final String code;
  final String givenName;
  final String familyName;
  final String nationality;

  /// Format ISO dari API, mis. "2006-08-25". Nullable bila tidak dikirim.
  final String? dateOfBirth;
  final String constructorName;

  /// ID tim dari API (mis. "mercedes"), dipakai untuk warna tim
  /// (lib/theme/team_colors.dart). String kosong bila tidak ada.
  final String constructorId;
  final String? imageUrl;

  const DriverStanding({
    required this.position,
    required this.points,
    required this.wins,
    required this.driverId,
    required this.permanentNumber,
    required this.code,
    required this.givenName,
    required this.familyName,
    required this.nationality,
    required this.dateOfBirth,
    required this.constructorName,
    required this.constructorId,
    required this.imageUrl,
  });

  String get fullName => '$givenName $familyName';

  /// Membaca satu elemen `StandingsLists[0].DriverStandings[i]`.
  factory DriverStanding.fromJson(Map<String, dynamic> json) {
    final driver = json['Driver'] as Map<String, dynamic>? ?? {};
    final constructors = json['Constructors'] as List<dynamic>? ?? [];
    final constructorIdValue = constructors.isNotEmpty
        ? (constructors[0] as Map<String, dynamic>)['constructorId']
        : null;

    // API mengirim angka sebagai String ("1", "12.5"), jadi pakai tryParse
    // agar tidak crash bila nilainya kosong atau tidak valid.
    return DriverStanding(
      position: int.tryParse(json['position']?.toString() ?? '') ?? 0,
      points: double.tryParse(json['points']?.toString() ?? '') ?? 0,
      wins: int.tryParse(json['wins']?.toString() ?? '') ?? 0,
      driverId: driver['driverId'] as String? ?? '',
      permanentNumber: int.tryParse(driver['permanentNumber']?.toString() ?? ''),
      code: driver['code'] as String? ?? '',
      givenName: driver['givenName'] as String? ?? '',
      familyName: driver['familyName'] as String? ?? '',
      nationality: driver['nationality'] as String? ?? '',
      dateOfBirth: driver['dateOfBirth'] as String?,
      constructorName: constructors.isNotEmpty
          ? (constructors[0] as Map<String, dynamic>)['name'] as String? ?? '-'
          : '-',
      // Pakai `is String` agar nilai non-String tidak membuat crash.
      constructorId: constructorIdValue is String ? constructorIdValue : '',
      // Jolpica tidak menyediakan foto; URL diisi belakangan dari media.json.
      imageUrl: null,
    );
  }

  /// Salinan objek dengan imageUrl baru (objek asli tidak diubah).
  DriverStanding withImageUrl(String? url) {
    return DriverStanding(
      position: position,
      points: points,
      wins: wins,
      driverId: driverId,
      permanentNumber: permanentNumber,
      code: code,
      givenName: givenName,
      familyName: familyName,
      nationality: nationality,
      dateOfBirth: dateOfBirth,
      constructorName: constructorName,
      constructorId: constructorId,
      imageUrl: url,
    );
  }
}
