import 'package:material_ui/material_ui.dart';

// Warna tim F1 2026 berdasarkan constructorId dari API Jolpica.
// Warna ini perkiraan buatan sendiri, BUKAN aset/warna resmi tim.
// Dipakai nanti untuk aksen kartu (belum dipakai di tampilan).
// Setiap warna dipilih agar tetap terlihat di tema terang maupun gelap.

const Color kMercedesColor = Color(0xFF00A19C); // Mercedes: teal khas Petronas
const Color kRedBullColor = Color(0xFF3671C6); // Red Bull: biru tua (dibuat agak terang agar terlihat di tema gelap)
const Color kFerrariColor = Color(0xFFE8002D); // Ferrari: merah Rosso
const Color kMcLarenColor = Color(0xFFFF8000); // McLaren: oranye papaya
const Color kAstonMartinColor = Color(0xFF229971); // Aston Martin: hijau balap
const Color kAlpineColor = Color(0xFFFF87BC); // Alpine: pink BWT (dipilih pink, bukan biru, agar beda dari tim biru lain)
const Color kWilliamsColor = Color(0xFF1868DB); // Williams: biru
const Color kRbColor = Color(0xFF6692FF); // RB (Racing Bulls): biru muda keputihan
const Color kHaasColor = Color(0xFF6C757D); // Haas: abu-abu gelap (lebih gelap dari warna "tidak dikenal")
const Color kAudiColor = Color(0xFFBB0A30); // Audi: merah tua/merah lava (lebih gelap dari Ferrari)
const Color kCadillacColor = Color(0xFFB89A5A); // Cadillac: emas sampanye dari lambang (hitam tidak terlihat di tema gelap)

/// Warna netral untuk constructorId kosong / tidak dikenal.
const Color kUnknownTeamColor = Color(0xFF9E9E9E);

/// Mengembalikan warna tim dari [constructorId] (tidak peka huruf besar/kecil
/// dan spasi di awal/akhir). ID yang tidak dikenal → [kUnknownTeamColor].
Color teamColor(String constructorId) {
  switch (constructorId.trim().toLowerCase()) {
    case 'mercedes':
      return kMercedesColor;
    case 'red_bull':
    case 'redbull': // alias: jaga-jaga perubahan penamaan di API
      return kRedBullColor;
    case 'ferrari':
      return kFerrariColor;
    case 'mclaren':
      return kMcLarenColor;
    case 'aston_martin':
      return kAstonMartinColor;
    case 'alpine':
      return kAlpineColor;
    case 'williams':
      return kWilliamsColor;
    case 'rb':
    case 'racing_bulls': // alias: nama baru tim di API
    case 'alphatauri': // alias: nama lama tim
      return kRbColor;
    case 'haas':
      return kHaasColor;
    case 'audi':
    case 'sauber': // alias: Audi dulu bernama Sauber di API
    case 'kick_sauber': // alias: nama sponsor lama
      return kAudiColor;
    case 'cadillac':
      return kCadillacColor;
    default:
      return kUnknownTeamColor;
  }
}

/// Warna teks yang terbaca di atas [c]: hitam untuk warna terang,
/// putih untuk warna gelap (berdasarkan luminans).
Color onTeamColor(Color c) {
  return c.computeLuminance() > 0.5 ? Colors.black : Colors.white;
}
