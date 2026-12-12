import 'package:material_ui/material_ui.dart';

import '../models/driver_standing.dart';
import '../models/favorite.dart';
import 'favorite_button.dart';
import 'network_image_box.dart';

/// Baris satu pembalap untuk mode tampilan "List" di tab Pembalap.
/// Versi ringkas dari DriverCard (mode "Grid").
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

  /// 427.0 → "427", 12.5 → "12.5"
  String get _pointsText {
    final p = standing.points;
    return p == p.roundToDouble() ? p.toStringAsFixed(0) : p.toString();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        minVerticalPadding: 12, // tinggi baris jauh di atas 48dp
        leading: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 36,
              child: Text(
                'P${standing.position}',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            // Tag SAMA dengan DriverCard & DriverDetailPage → animasi Hero.
            Hero(
              tag: 'driver-${standing.driverId}',
              child: Material(
                type: MaterialType.transparency,
                child: NetworkImageBox(
                  url: standing.imageUrl,
                  fallbackText: _fallbackText,
                  width: 48,
                  height: 48,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
        title: Text(
          standing.fullName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          '${standing.constructorName} • $_pointsText poin',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        // Tombol favorit (IconButton 48x48dp) punya tooltip sendiri.
        trailing: FavoriteButton(
          type: Favorite.typeDriver,
          refId: standing.driverId,
          title: standing.fullName,
          subtitle: standing.constructorName,
        ),
      ),
    );
  }
}
