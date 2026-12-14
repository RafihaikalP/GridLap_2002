// Layout responsif (bonus): jumlah kolom grid ditentukan dari LEBAR yang
// tersedia, bukan dari jenis perangkat. Fungsi di sini murni (input angka →
// output angka) sehingga mudah diuji dengan unit test.

/// Batas lebar (dp) mengikuti Material window size classes:
/// compact < 600, medium 600–839, expanded ≥ 840.
const double breakpointMedium = 600;
const double breakpointExpanded = 840;

/// Jumlah kolom grid untuk lebar [width] (dp).
/// - < 600   → 2 (HP tegak)
/// - 600–839 → 3 (HP mendatar / tablet kecil)
/// - ≥ 840   → 4 (tablet / layar lebar)
/// Catatan: HP mendatar umumnya 640–900 dp, jadi biasanya 3 kolom; HP yang
/// sangat lebar saat mendatar bisa mendapat 4 kolom. Ini disengaja: yang
/// menentukan adalah ruang yang ada, bukan orientasi.
int gridColumnsFor(double width) {
  if (width >= breakpointExpanded) return 4;
  if (width >= breakpointMedium) return 3;
  return 2;
}

/// Rasio lebar : tinggi kartu untuk [columns] kolom.
/// Bagian teks di bawah gambar tingginya tetap (~76 dp). Semakin banyak
/// kolom, kartu sedikit dibuat lebih "pendek" agar lebih banyak baris
/// terlihat di layar mendatar; tinggi kartu tetap jauh di atas 76 dp
/// sehingga tidak overflow.
double gridAspectRatioFor(int columns) {
  if (columns >= 4) return 0.8;
  if (columns == 3) return 0.75;
  return 0.7; // 2 kolom: lebih tinggi daripada lebar (seperti sebelumnya)
}
