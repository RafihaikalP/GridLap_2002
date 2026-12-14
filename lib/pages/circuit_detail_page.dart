import 'package:material_ui/material_ui.dart';

import '../models/circuit.dart';
import '../widgets/circuit_card.dart';
import '../widgets/info_row.dart';

// Warna gelap untuk petunjuk di atas latar peta yang selalu terang.
const Color _kHintTextColor = Color(0xFF374151);

/// Halaman detail satu sirkuit.
/// Data [circuit] diterima lewat constructor dari HomePage (W1).
///
/// Susunan: AppBar → peta besar yang bisa dicubit (zoom) → kartu lokasi.
/// StatefulWidget karena menyimpan TransformationController (zoom peta).
class CircuitDetailPage extends StatefulWidget {
  const CircuitDetailPage({super.key, required this.circuit});

  final Circuit circuit;

  @override
  State<CircuitDetailPage> createState() => _CircuitDetailPageState();
}

class _CircuitDetailPageState extends State<CircuitDetailPage> {
  // Menyimpan posisi & skala zoom peta; dipakai tombol "Atur ulang zoom".
  final _transform = TransformationController();

  @override
  void dispose() {
    _transform.dispose(); // controller wajib dibuang agar tidak bocor memori
    super.dispose();
  }

  void _resetZoom() => _transform.value = Matrix4.identity();

  /// Teks kosong ditampilkan sebagai '-'.
  String _orDash(String value) => value.isEmpty ? '-' : value;

  /// Koordinat 4 desimal, mis. "-37.8497, 144.9680".
  String get _coordinates =>
      '${widget.circuit.lat.toStringAsFixed(4)}, '
      '${widget.circuit.long.toStringAsFixed(4)}';

  @override
  Widget build(BuildContext context) {
    final circuit = widget.circuit;

    return Scaffold(
      appBar: AppBar(title: Text(circuit.circuitName)),
      // ListView agar bisa digulir dan tidak overflow di layar kecil.
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Lebar maksimum 640 agar peta tidak terlalu tinggi di layar lebar.
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Card(
                key: const ValueKey('circuit-map-card'),
                margin: EdgeInsets.zero,
                // Latar terang tetap (juga di tema gelap), sama dengan CircuitCard.
                color: kTrackMapBackground,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: Stack(
                    children: [
                      Positioned.fill(child: _buildZoomableMap(circuit)),
                      // Petunjuk gesture cubit.
                      const PositionedDirectional(
                        start: 8,
                        bottom: 8,
                        child: _PinchHint(),
                      ),
                      // Tombol kembalikan zoom ke awal (IconButton = 48dp).
                      PositionedDirectional(
                        end: 4,
                        top: 4,
                        child: IconButton(
                          tooltip: 'Atur ulang zoom',
                          color: _kHintTextColor,
                          onPressed: _resetZoom,
                          icon: const Icon(Icons.zoom_out_map),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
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
        ],
      ),
    );
  }

  /// Hero DI LUAR InteractiveViewer: ukuran & posisi Hero = kotak peta
  /// yang tetap, jadi animasi "terbang" dari/ke CircuitCard tetap tepat
  /// walau peta sedang di-zoom.
  Widget _buildZoomableMap(Circuit circuit) {
    return Hero(
      tag: 'circuit-${circuit.circuitId}',
      // Saat terbang cukup gambar peta saja (tanpa InteractiveViewer),
      // agar tidak ada dua InteractiveViewer dengan controller yang sama.
      flightShuttleBuilder: (_, _, _, _, _) => Material(
        type: MaterialType.transparency,
        child: CircuitMap(
          circuit: circuit,
          width: double.infinity,
          height: double.infinity,
        ),
      ),
      // Material transparan: teks cadangan tidak bergaris kuning saat animasi.
      child: Material(
        type: MaterialType.transparency,
        child: InteractiveViewer(
          transformationController: _transform,
          minScale: 1,
          maxScale: 5,
          boundaryMargin: const EdgeInsets.all(16),
          child: Semantics(
            label: 'Gambar ${circuit.circuitName}',
            image: true,
            // Latar terang + contain + cadangan sama dengan CircuitCard
            // agar animasi Hero tidak berubah warna.
            child: CircuitMap(
              circuit: circuit,
              width: double.infinity,
              height: double.infinity,
            ),
          ),
        ),
      ),
    );
  }
}

/// Label kecil "Cubit untuk memperbesar" di pojok peta.
class _PinchHint extends StatelessWidget {
  const _PinchHint();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.pinch, size: 16, color: _kHintTextColor),
          const SizedBox(width: 6),
          Text(
            'Cubit untuk memperbesar',
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: _kHintTextColor),
          ),
        ],
      ),
    );
  }
}
