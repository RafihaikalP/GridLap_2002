import 'package:material_ui/material_ui.dart';

import '../models/driver_standing.dart';
import '../models/favorite.dart';
import '../theme/team_colors.dart';
import 'favorite_button.dart';
import 'network_image_box.dart';
import 'position_badge.dart';

/// Kartu satu pembalap di grid klasemen.
///
/// Susunan (atas → bawah):
/// - Area foto: foto/kotak kode (Hero) + gradasi gelap + nomor besar
///   transparan + nama putih; lencana posisi kiri atas, tombol hati kanan atas.
/// - Bagian info: titik warna tim + nama tim, lalu poin (tebal) & kemenangan.
/// - Garis warna tim vertikal di tepi kiri kartu.
class DriverCard extends StatelessWidget {
  const DriverCard({super.key, required this.standing, this.onTap});

  final DriverStanding standing;
  final VoidCallback? onTap;

  /// Kode pembalap (mis. "ANT"); jika kosong pakai inisial nama.
  String get _fallbackText {
    if (standing.code.isNotEmpty) return standing.code;
    final first = standing.givenName.isNotEmpty ? standing.givenName[0] : '';
    final last = standing.familyName.isNotEmpty ? standing.familyName[0] : '';
    final initials = '$first$last'.toUpperCase();
    return initials.isEmpty ? '?' : initials;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final team = teamColor(standing.constructorId);
    final points = formatPoints(standing.points);

    // Stack luar: tombol hati diletakkan DI LUAR Semantics kartu
    // (excludeSemantics) agar tetap terbaca pembaca layar dan bisa ditekan
    // terpisah dari InkWell kartu.
    return Stack(
      children: [
        Positioned.fill(
          child: Semantics(
            // Satu kalimat utuh untuk pembaca layar.
            label:
                'Posisi ${standing.position}, ${standing.fullName}, '
                '${standing.constructorName}, $points poin, '
                '${standing.wins} menang',
            button: onTap != null,
            excludeSemantics: true,
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Garis warna tim di tepi kiri.
                    Container(width: 5, color: team),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: _buildPhoto(theme, team)),
                          _buildInfo(theme, team, points),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Tombol favorit di pojok kanan atas, di atas foto.
        Positioned(
          top: 6,
          right: 6,
          child: Container(
            decoration: BoxDecoration(
              // Latar bulat agar ikon tetap kontras di atas foto.
              color: colorScheme.surface.withValues(alpha: 0.85),
              shape: BoxShape.circle,
            ),
            child: FavoriteButton(
              type: Favorite.typeDriver,
              refId: standing.driverId,
              title: standing.fullName,
              subtitle: standing.constructorName,
            ),
          ),
        ),
      ],
    );
  }

  /// Foto + gradasi + nomor besar + nama + lencana posisi.
  Widget _buildPhoto(ThemeData theme, Color team) {
    final number = standing.permanentNumber;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Tag sama dengan DriverDetailPage → animasi Hero.
        Hero(
          tag: 'driver-${standing.driverId}',
          // Material transparan: teks cadangan tidak bergaris
          // kuning saat gambar "terbang".
          child: Material(
            type: MaterialType.transparency,
            child: NetworkImageBox(
              url: standing.imageUrl,
              fallbackText: _fallbackText,
              fallbackColor: teamTintedSurface(team, theme.colorScheme),
            ),
          ),
        ),
        // Gradasi transparan → hitam agar teks putih terbaca di foto apa pun.
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0.45, 1.0],
              colors: [Colors.transparent, Color(0xBF000000)], // hitam 75%
            ),
          ),
        ),
        // Nomor balap besar & samar di belakang nama (hiasan saja).
        if (number != null)
          Positioned(
            right: 6,
            bottom: -6,
            child: ExcludeSemantics(
              child: Text(
                '$number',
                maxLines: 1,
                style: theme.textTheme.displayMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.18),
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
            ),
          ),
        // Nama: depan kecil, belakang tebal (putih di atas gradasi).
        Positioned(
          left: 10,
          right: 10,
          bottom: 8,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                standing.givenName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
              Text(
                standing.familyName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
        Positioned(
          top: 8,
          left: 8,
          child: PositionBadge(position: standing.position),
        ),
      ],
    );
  }

  /// Nama tim (dengan titik warna tim), lalu poin tebal & jumlah menang.
  Widget _buildInfo(ThemeData theme, Color team, String points) {
    final colorScheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TeamDot(color: team),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  standing.constructorName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  '$points poin',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '${standing.wins} menang',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
