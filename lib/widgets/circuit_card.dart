import 'package:material_ui/material_ui.dart';

import '../models/circuit.dart';
import 'network_image_box.dart';

/// Kartu satu sirkuit di daftar sirkuit.
class CircuitCard extends StatelessWidget {
  const CircuitCard({super.key, required this.circuit, this.onTap});

  final Circuit circuit;
  final VoidCallback? onTap;

  /// Inisial dari nama sirkuit, mis. "Albert Park Grand Prix Circuit" → "AP".
  String get _initials {
    final words = circuit.circuitName
        .split(' ')
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase());
    final result = words.join();
    return result.isEmpty ? '?' : result;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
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
                    child: NetworkImageBox(
                      url: circuit.imageUrl,
                      fallbackText: _initials,
                      width: 64,
                      height: 64,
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
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const ExcludeSemantics(
                            child: Icon(Icons.place_outlined, size: 16),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              circuit.location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
