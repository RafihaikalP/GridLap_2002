import 'package:material_ui/material_ui.dart';

import '../models/driver_standing.dart';
import '../theme/team_colors.dart';
import 'network_image_box.dart';
import 'position_badge.dart';

/// Podium 3 besar di atas grid/list tab Pembalap.
///
/// Urutan kolom: P2 (kiri) – P1 (tengah) – P3 (kanan), rata bawah
/// (CrossAxisAlignment.end) sehingga P1 yang paling tinggi.
/// Bila pembalap kurang dari 3, posisi yang kosong tetap disisakan
/// (P1 tetap di tengah).
class Podium extends StatelessWidget {
  const Podium({super.key, required this.top3, required this.onTap});

  /// Pembalap posisi 1–3 (urutan bebas; dipetakan lewat [position]).
  final List<DriverStanding> top3;

  /// Dipanggil saat satu kolom podium ditekan (buka halaman detail).
  final void Function(DriverStanding) onTap;

  /// Urutan tampil dari kiri ke kanan.
  static const List<int> _order = [2, 1, 3];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // posisi → pembalap, agar tidak bergantung pada urutan list.
    final byPosition = {
      for (final d in top3)
        if (d.position >= 1 && d.position <= 3) d.position: d,
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Podium',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Lebar podium dibatasi agar tidak terlalu melebar di tablet.
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final pos in _order)
                    Expanded(
                      child: byPosition[pos] == null
                          // Posisi kosong: ruang tetap ada agar P1 di tengah.
                          ? const SizedBox.shrink()
                          : _PodiumColumn(
                              standing: byPosition[pos]!,
                              onTap: () => onTap(byPosition[pos]!),
                            ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Satu kolom podium: foto bulat (Hero) → nama → poin → balok bernomor.
class _PodiumColumn extends StatelessWidget {
  const _PodiumColumn({required this.standing, required this.onTap});

  final DriverStanding standing;
  final VoidCallback onTap;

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
    final position = standing.position;
    final medal = medalColor(position) ?? theme.colorScheme.outline;
    final team = teamColor(standing.constructorId);
    final points = formatPoints(standing.points);

    // P1 lebih besar & baloknya lebih tinggi.
    final photoSize = position == 1 ? 84.0 : 64.0;
    final blockHeight = switch (position) {
      1 => 72.0,
      2 => 52.0,
      _ => 40.0,
    };

    return Semantics(
      button: true,
      label: 'Podium posisi $position, ${standing.fullName}, $points poin',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Cincin warna medali di sekeliling foto.
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(color: medal, shape: BoxShape.circle),
                // Tag sama dengan kartu & DriverDetailPage → animasi Hero.
                child: Hero(
                  tag: 'driver-${standing.driverId}',
                  child: Material(
                    type: MaterialType.transparency,
                    child: ClipOval(
                      child: NetworkImageBox(
                        url: standing.imageUrl,
                        fallbackText: _fallbackText,
                        fallbackColor: teamTintedSurface(
                          team,
                          theme.colorScheme,
                        ),
                        width: photoSize,
                        height: photoSize,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                standing.familyName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '$points poin',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              // Balok podium berwarna medali dengan nomor posisi.
              Container(
                height: blockHeight,
                width: double.infinity,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: medal,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(8),
                  ),
                ),
                child: Text(
                  '$position',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: onTeamColor(medal),
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
