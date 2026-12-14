import 'package:material_ui/material_ui.dart';

import '../models/driver_standing.dart';
import '../models/favorite.dart';
import '../theme/team_colors.dart';
import 'favorite_button.dart';
import 'network_image_box.dart';
import 'position_badge.dart';

/// Baris satu pembalap untuk mode tampilan "List" di tab Pembalap.
/// Versi ringkas dari DriverCard (mode "Grid") dengan gaya yang sama:
/// garis warna tim di kiri → lencana posisi → foto kecil (Hero) →
/// nama / tim / poin → tombol hati. Nomor balap samar di latar kanan.
class DriverListTile extends StatelessWidget {
  const DriverListTile({super.key, required this.standing, this.onTap});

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
    final number = standing.permanentNumber;

    // Sama seperti DriverCard: tombol hati di luar Semantics kartu agar
    // tetap terbaca TalkBack dan tidak memicu onTap kartu.
    return Stack(
      children: [
        Semantics(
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
              child: Container(
                // Garis warna tim di tepi kiri (border, jadi tinggi baris
                // tetap mengikuti isi).
                decoration: BoxDecoration(
                  border: Border(left: BorderSide(color: team, width: 5)),
                ),
                child: Stack(
                  children: [
                    // Nomor balap besar & samar di kanan (hiasan saja).
                    if (number != null)
                      Positioned(
                        top: 0,
                        bottom: 0,
                        right: 56,
                        child: ExcludeSemantics(
                          child: Center(
                            child: Text(
                              '$number',
                              maxLines: 1,
                              style: theme.textTheme.displaySmall?.copyWith(
                                color: colorScheme.onSurface.withValues(
                                  alpha: 0.08,
                                ),
                                fontWeight: FontWeight.w900,
                                height: 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    Padding(
                      // Kanan 56: ruang untuk tombol hati 48dp.
                      padding: const EdgeInsets.fromLTRB(8, 8, 56, 8),
                      child: Row(
                        children: [
                          PositionBadge(
                            position: standing.position,
                            dense: true,
                          ),
                          const SizedBox(width: 10),
                          // Tag SAMA dengan DriverCard & DriverDetailPage → Hero.
                          Hero(
                            tag: 'driver-${standing.driverId}',
                            child: Material(
                              type: MaterialType.transparency,
                              child: NetworkImageBox(
                                url: standing.imageUrl,
                                fallbackText: _fallbackText,
                                fallbackColor: teamTintedSurface(
                                  team,
                                  colorScheme,
                                ),
                                width: 52,
                                height: 52,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: _buildTexts(theme, team, points)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Tombol favorit (IconButton 48x48dp) di tengah kanan.
        Positioned(
          top: 0,
          bottom: 0,
          right: 8,
          child: Center(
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

  /// Nama (belakang tebal), tim dengan titik warna, poin tebal.
  Widget _buildTexts(ThemeData theme, Color team, String points) {
    final colorScheme = theme.colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: '${standing.givenName} '),
              TextSpan(
                text: standing.familyName,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall,
        ),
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
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
              child: Text(
                '$points poin',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(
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
    );
  }
}
