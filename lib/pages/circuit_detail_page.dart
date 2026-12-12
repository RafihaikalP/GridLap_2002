import 'package:material_ui/material_ui.dart';

import '../models/circuit.dart';
import '../widgets/info_row.dart';
import '../widgets/network_image_box.dart';

/// Halaman detail satu sirkuit.
/// Data [circuit] diterima lewat constructor dari HomePage (W1).
class CircuitDetailPage extends StatelessWidget {
  const CircuitDetailPage({super.key, required this.circuit});

  final Circuit circuit;

  /// Sama seperti CircuitCard: inisial dua kata pertama nama sirkuit.
  String get _initials {
    final words = circuit.circuitName
        .split(' ')
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase());
    final result = words.join();
    return result.isEmpty ? '?' : result;
  }

  /// Teks kosong ditampilkan sebagai '-'.
  String _orDash(String value) => value.isEmpty ? '-' : value;

  /// Koordinat 4 desimal, mis. "-37.8497, 144.9680".
  String get _coordinates =>
      '${circuit.lat.toStringAsFixed(4)}, ${circuit.long.toStringAsFixed(4)}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(circuit.circuitName)),
      // ListView agar bisa digulir dan tidak overflow di layar kecil.
      body: ListView(
        children: [
          // Tag Hero harus SAMA dengan tag di CircuitCard agar gambar "terbang".
          Hero(
            tag: 'circuit-${circuit.circuitId}',
            // Material transparan: teks cadangan tidak bergaris kuning saat animasi.
            child: Material(
              type: MaterialType.transparency,
              child: Semantics(
                label: 'Gambar ${circuit.circuitName}',
                image: true,
                child: NetworkImageBox(
                  url: circuit.imageUrl,
                  fallbackText: _initials,
                  height: 240,
                  width: double.infinity,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Card(
              child: Column(
                children: [
                  InfoRow(
                    icon: Icons.flag_outlined,
                    label: 'Nama sirkuit',
                    value: _orDash(circuit.circuitName),
                  ),
                  InfoRow(
                    icon: Icons.location_city_outlined,
                    label: 'Kota',
                    value: _orDash(circuit.locality),
                  ),
                  InfoRow(
                    icon: Icons.public,
                    label: 'Negara',
                    value: _orDash(circuit.country),
                  ),
                  InfoRow(
                    icon: Icons.place_outlined,
                    label: 'Koordinat',
                    value: _coordinates,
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
