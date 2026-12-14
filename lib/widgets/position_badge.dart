import 'package:material_ui/material_ui.dart';

import '../theme/team_colors.dart';

// Warna medali untuk 3 besar klasemen (dipakai DriverCard & DriverListTile).
const Color kMedalGold = Color(0xFFD4AF37); // P1 emas
const Color kMedalSilver = Color(0xFFC0C0C0); // P2 perak
const Color kMedalBronze = Color(0xFFCD7F32); // P3 perunggu

/// Warna medali untuk [position] 1–3; posisi lain → null (pakai warna netral).
Color? medalColor(int position) {
  switch (position) {
    case 1:
      return kMedalGold;
    case 2:
      return kMedalSilver;
    case 3:
      return kMedalBronze;
    default:
      return null;
  }
}

/// Kotak kecil berisi "P1", "P2", dst.
/// P1–P3 berwarna medali; posisi lain memakai warna permukaan tema.
class PositionBadge extends StatelessWidget {
  const PositionBadge({super.key, required this.position, this.dense = false});

  final int position;

  /// true = versi kecil untuk baris list.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final background =
        medalColor(position) ?? theme.colorScheme.surfaceContainerHighest;
    // Warna teks dipilih dari luminans latar agar selalu kontras
    // (helper yang sama dengan warna tim).
    final foreground = onTeamColor(background);

    return Container(
      constraints: const BoxConstraints(minWidth: 36),
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 6 : 8,
        vertical: dense ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 1)),
        ],
      ),
      child: Text(
        'P$position',
        textAlign: TextAlign.center,
        maxLines: 1,
        style: theme.textTheme.labelLarge?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Bulatan kecil berwarna tim, diletakkan di depan nama tim.
class TeamDot extends StatelessWidget {
  const TeamDot({super.key, required this.color, this.size = 8});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

/// Latar foto cadangan: warna tim 30% di atas permukaan tema, sehingga
/// tetap lembut di tema terang dan tidak menyilaukan di tema gelap.
Color teamTintedSurface(Color team, ColorScheme colorScheme) {
  return Color.alphaBlend(
    team.withValues(alpha: 0.3),
    colorScheme.surfaceContainerHighest,
  );
}

/// 427.0 → "427", 12.5 → "12.5"
String formatPoints(double p) {
  return p == p.roundToDouble() ? p.toStringAsFixed(0) : p.toString();
}
