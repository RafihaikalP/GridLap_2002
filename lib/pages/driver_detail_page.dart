import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/driver_standing.dart';
import '../models/favorite.dart';
import '../providers/favorite_provider.dart';
import '../theme/team_colors.dart';
import '../widgets/favorite_button.dart';
import '../widgets/info_row.dart';
import '../widgets/network_image_box.dart';
import '../widgets/note_section.dart';
import '../widgets/position_badge.dart';

/// Halaman detail satu pembalap.
/// Data [standing] diterima lewat constructor dari HomePage (W1).
///
/// Susunan: SliverAppBar besar (foto + nama, menyusut saat digulir)
/// → 4 kartu statistik → tombol simpan → kartu info → catatan saya.
class DriverDetailPage extends StatelessWidget {
  const DriverDetailPage({super.key, required this.standing});

  final DriverStanding standing;

  /// Sama seperti DriverCard: kode pembalap, atau inisial nama.
  String get _fallbackText {
    if (standing.code.isNotEmpty) return standing.code;
    final first = standing.givenName.isNotEmpty ? standing.givenName[0] : '';
    final last = standing.familyName.isNotEmpty ? standing.familyName[0] : '';
    final initials = '$first$last'.toUpperCase();
    return initials.isEmpty ? '?' : initials;
  }

  /// Teks kosong ditampilkan sebagai '-'.
  String _orDash(String value) => value.isEmpty ? '-' : value;

  /// "2006-08-25" → "25 Agustus 2006". Tanpa package intl, cukup daftar bulan.
  String _formatDate(String? iso) {
    final date = DateTime.tryParse(iso ?? '');
    if (date == null) return '-';
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final team = teamColor(standing.constructorId);
    // Warna tim digelapkan 35% → teks/ikon putih selalu terbaca.
    final barColor = Color.alphaBlend(
      Colors.black.withValues(alpha: 0.35),
      team,
    );
    final onBar = onTeamColor(barColor);
    final number = standing.permanentNumber?.toString() ?? '-';

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true, // tetap terlihat (menyusut) saat digulir
            expandedHeight: 320,
            backgroundColor: barColor,
            foregroundColor: onBar, // tombol kembali & ikon
            surfaceTintColor: Colors.transparent,
            actions: [
              // Tombol hati yang sama dengan di DriverCard (Home).
              // Warna "error" (merah) diganti onBar agar hati terisi tetap
              // terlihat di atas warna tim merah (Ferrari/Audi).
              Theme(
                data: theme.copyWith(
                  colorScheme: colorScheme.copyWith(error: onBar),
                ),
                child: FavoriteButton(
                  type: Favorite.typeDriver,
                  refId: standing.driverId,
                  title: standing.fullName,
                  subtitle: standing.constructorName,
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              centerTitle: true,
              // Kiri-kanan 56dp: judul tidak menimpa tombol kembali & hati.
              titlePadding: const EdgeInsetsDirectional.only(
                start: 56,
                end: 56,
                bottom: 16,
              ),
              // Nama depan biasa + nama belakang tebal, satu baris.
              title: Text.rich(
                TextSpan(
                  children: [
                    if (standing.givenName.isNotEmpty)
                      TextSpan(text: '${standing.givenName} '),
                    TextSpan(
                      text: standing.familyName,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                // FlexibleSpaceBar tidak memakai foregroundColor → warna
                // diisi sendiri agar kontras dengan bawah gradasi.
                style: TextStyle(color: onBar, fontWeight: FontWeight.w500),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Tag Hero harus SAMA dengan tag di DriverCard agar gambar "terbang".
                  Hero(
                    tag: 'driver-${standing.driverId}',
                    // Material transparan: teks cadangan tidak bergaris kuning saat animasi.
                    child: Material(
                      type: MaterialType.transparency,
                      child: Semantics(
                        // container: node sendiri, tidak digabung dengan judul.
                        container: true,
                        label: 'Foto ${standing.fullName}',
                        image: true,
                        excludeSemantics:
                            true, // teks cadangan tidak dibaca dobel
                        child: NetworkImageBox(
                          url: standing.imageUrl,
                          fallbackText: _fallbackText,
                          // Warna sama dengan kartu/podium → warna tidak berubah saat Hero terbang.
                          fallbackColor: teamTintedSurface(team, colorScheme),
                          width: double.infinity,
                          height: double.infinity,
                        ),
                      ),
                    ),
                  ),
                  // Gradasi: gelap tipis di atas (ikon terbaca), lalu
                  // transparan, lalu warna tim pekat di bawah (judul terbaca).
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0, 0.3, 0.6, 1],
                          colors: [
                            Colors.black.withValues(alpha: 0.4),
                            Colors.transparent,
                            barColor.withValues(alpha: 0.6),
                            barColor,
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Nomor permanen besar & samar sebagai hiasan.
                  if (standing.permanentNumber != null)
                    PositionedDirectional(
                      end: 16,
                      bottom: 56,
                      child: ExcludeSemantics(
                        child: Text(
                          number,
                          style: theme.textTheme.displayLarge?.copyWith(
                            color: onBar.withValues(alpha: 0.3),
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            sliver: SliverList.list(
              children: [
                // a. Empat kartu statistik dengan lebar sama.
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        label: 'Posisi',
                        value: 'P${standing.position}',
                        semanticsLabel: 'Posisi ${standing.position}',
                        // Aksen medali untuk P1–P3.
                        accent: medalColor(standing.position),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatCard(
                        label: 'Poin',
                        value: formatPoints(standing.points),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatCard(
                        label: 'Menang',
                        value: '${standing.wins}',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      // permanentNumber bisa null (pembalap lama) → '-'.
                      child: _StatCard(label: 'Nomor', value: number),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // b. Tombol besar "Simpan ke favorit"; status ikut provider yang sama.
                _SaveButton(standing: standing),
                const SizedBox(height: 16),
                // c. Info pembalap.
                Card(
                  margin: EdgeInsets.zero,
                  child: Column(
                    children: [
                      InfoRow(
                        icon: Icons.groups_outlined,
                        label: 'Tim',
                        value: _orDash(standing.constructorName),
                        trailing: TeamDot(color: team, size: 14),
                      ),
                      InfoRow(
                        icon: Icons.badge_outlined,
                        label: 'Kode',
                        value: _orDash(standing.code),
                      ),
                      InfoRow(
                        icon: Icons.public,
                        label: 'Kebangsaan',
                        value: _orDash(standing.nationality),
                      ),
                      InfoRow(
                        icon: Icons.cake_outlined,
                        label: 'Tanggal lahir',
                        value: _formatDate(standing.dateOfBirth),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // d. Catatan pribadi (SQLite) lewat NoteProvider: tambah, tampil, hapus.
                NoteSection(driverId: standing.driverId),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu kecil: label di atas, angka besar tebal di bawah.
class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    this.semanticsLabel,
    this.accent,
  });

  final String label;
  final String value;

  /// Kalimat untuk pembaca layar; null = "label value", mis. "Poin 427".
  final String? semanticsLabel;

  /// Warna garis tepi (medali); null = tanpa garis.
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Semantics(
      container: true, // satu node per kartu, tidak digabung dengan kartu lain
      label: semanticsLabel ?? '$label $value',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(12),
          border: accent != null ? Border.all(color: accent!, width: 2) : null,
        ),
        child: Column(
          children: [
            // FittedBox: teks mengecil bila kartu sempit (layar 360dp).
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tombol simpan di badan halaman. Membaca status dari FavoriteProvider
/// yang sama dengan tombol hati di AppBar, jadi keduanya selalu sinkron (W3).
class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.standing});

  final DriverStanding standing;

  @override
  Widget build(BuildContext context) {
    final isFav = context.watch<FavoriteProvider>().isFavorite(
      Favorite.typeDriver,
      standing.driverId,
    );

    return FilledButton.icon(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
      onPressed: () => context.read<FavoriteProvider>().toggle(
        type: Favorite.typeDriver,
        refId: standing.driverId,
        title: standing.fullName,
        subtitle: standing.constructorName,
      ),
      icon: Icon(isFav ? Icons.favorite : Icons.favorite_border),
      label: Text(isFav ? 'Tersimpan' : 'Simpan ke favorit'),
    );
  }
}
