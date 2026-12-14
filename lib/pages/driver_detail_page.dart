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

  /// 427.0 → "427", 12.5 → "12.5"
  String get _pointsText {
    final p = standing.points;
    return p == p.roundToDouble() ? p.toStringAsFixed(0) : p.toString();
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
    return Scaffold(
      appBar: AppBar(
        title: Text(standing.fullName),
        actions: [
          // Tombol hati yang sama dengan di DriverCard (Home).
          FavoriteButton(
            type: Favorite.typeDriver,
            refId: standing.driverId,
            title: standing.fullName,
            subtitle: standing.constructorName,
          ),
        ],
      ),
      // ListView agar bisa digulir dan tidak overflow di layar kecil.
      body: ListView(
        children: [
          // Tag Hero harus SAMA dengan tag di DriverCard agar gambar "terbang".
          Hero(
            tag: 'driver-${standing.driverId}',
            // Material transparan: teks cadangan tidak bergaris kuning saat animasi.
            child: Material(
              type: MaterialType.transparency,
              child: Semantics(
                label: 'Foto ${standing.fullName}',
                image: true,
                child: NetworkImageBox(
                  url: standing.imageUrl,
                  fallbackText: _fallbackText,
                  // Warna sama dengan kartu/podium → warna tidak berubah saat Hero terbang.
                  fallbackColor: teamTintedSurface(
                    teamColor(standing.constructorId),
                    Theme.of(context).colorScheme,
                  ),
                  height: 280,
                  width: double.infinity,
                ),
              ),
            ),
          ),
          // Tombol besar "Simpan ke favorit"; status ikut provider yang sama.
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: _SaveButton(standing: standing),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Card(
              child: Column(
                children: [
                  InfoRow(
                    icon: Icons.emoji_events_outlined,
                    label: 'Posisi klasemen',
                    value: 'P${standing.position}',
                  ),
                  InfoRow(
                    icon: Icons.star_outline,
                    label: 'Poin',
                    value: _pointsText,
                  ),
                  InfoRow(
                    icon: Icons.military_tech_outlined,
                    label: 'Menang',
                    value: '${standing.wins}',
                  ),
                  InfoRow(
                    icon: Icons.groups_outlined,
                    label: 'Tim',
                    value: _orDash(standing.constructorName),
                  ),
                  InfoRow(
                    icon: Icons.tag,
                    label: 'Nomor',
                    // permanentNumber bisa null (pembalap lama).
                    value: standing.permanentNumber?.toString() ?? '-',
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
          ),
          // Catatan pribadi (SQLite) lewat NoteProvider: tambah, tampil, hapus.
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
            child: NoteSection(driverId: standing.driverId),
          ),
        ],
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
