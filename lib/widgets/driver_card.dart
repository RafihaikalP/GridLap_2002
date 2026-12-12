import 'package:material_ui/material_ui.dart';

import '../models/driver_standing.dart';
import '../models/favorite.dart';
import 'favorite_button.dart';
import 'network_image_box.dart';

/// Kartu satu pembalap di grid klasemen.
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

  /// 427.0 → "427", 12.5 → "12.5"
  String get _pointsText {
    final p = standing.points;
    return p == p.roundToDouble() ? p.toStringAsFixed(0) : p.toString();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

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
                '${standing.constructorName}, $_pointsText poin',
            button: onTap != null,
            excludeSemantics: true,
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Gambar + lencana posisi di pojok kiri atas.
                    Expanded(
                      child: Stack(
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
                              ),
                            ),
                          ),
                          Positioned(
                            top: 8,
                            left: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.primary,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'P${standing.position}',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: colorScheme.onPrimary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            standing.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            standing.constructorName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$_pointsText poin',
                            maxLines: 1,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Tombol favorit di pojok kanan atas, di atas gambar.
        Positioned(
          top: 8,
          right: 8,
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
}
