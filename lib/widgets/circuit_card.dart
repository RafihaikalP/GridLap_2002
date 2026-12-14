import 'package:material_ui/material_ui.dart';

import '../models/circuit.dart';
import 'network_image_box.dart';

/// Latar peta sirkuit: SELALU terang (juga di tema gelap) karena gambar
/// peta berupa PNG transparan dengan garis gelap.
const Color kTrackMapBackground = Color(0xFFF4F5F7);

// Warna gelap untuk ikon & teks cadangan di atas latar terang.
const Color _kMapIconColor = Color(0xFF6B7280);
const Color _kMapTextColor = Color(0xFF374151);

/// Inisial dari nama sirkuit, mis. "Albert Park Grand Prix Circuit" → "AP".
String circuitInitials(String name) {
  final words = name
      .split(' ')
      .where((w) => w.isNotEmpty)
      .take(2)
      .map((w) => w[0].toUpperCase());
  final result = words.join();
  return result.isEmpty ? '?' : result;
}

/// Kotak peta sirkuit (dipakai CircuitCard & CircuitDetailPage agar
/// animasi Hero tidak berubah warna).
class CircuitMap extends StatelessWidget {
  const CircuitMap({
    super.key,
    required this.circuit,
    this.width,
    this.height,
    this.borderRadius,
  });

  final Circuit circuit;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final initials = circuitInitials(circuit.circuitName);
    return NetworkImageBox(
      url: circuit.imageUrl,
      fallbackText: initials,
      width: width,
      height: height,
      fit: BoxFit.contain, // peta utuh, tidak terpotong
      background: kTrackMapBackground,
      padding: const EdgeInsets.all(8), // garis tidak menempel tepi
      borderRadius: borderRadius,
      // Cadangan: ikon bendera + inisial, warna gelap di latar terang.
      fallback: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.flag, size: 28, color: _kMapIconColor),
              const SizedBox(height: 4),
              Text(
                initials,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: _kMapTextColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu satu sirkuit di daftar sirkuit: peta di kiri, teks di kanan.
class CircuitCard extends StatelessWidget {
  const CircuitCard({super.key, required this.circuit, this.onTap});

  final Circuit circuit;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Semantics(
      // Satu kalimat utuh untuk pembaca layar.
      label: 'Sirkuit ${circuit.circuitName}, ${circuit.location}',
      button: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72), // ≥48dp
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  // Tag sama dengan CircuitDetailPage → animasi Hero.
                  Hero(
                    tag: 'circuit-${circuit.circuitId}',
                    // Material transparan: teks cadangan tidak bergaris
                    // kuning saat gambar "terbang".
                    child: Material(
                      type: MaterialType.transparency,
                      child: CircuitMap(
                        circuit: circuit,
                        width: 120,
                        height: 90,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          circuit.circuitName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              Icons.location_on,
                              size: 16,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                circuit.location,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Penanda bisa ditekan → halaman detail.
                  Icon(
                    Icons.chevron_right,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
