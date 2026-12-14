import 'package:material_ui/material_ui.dart';

import 'state_layout.dart';

/// Keadaan "error": ikon besar dalam lingkaran, judul, pesan kesalahan dari
/// provider, dan tombol "Coba lagi" yang menonjol.
/// Widget ini tidak memanggil API sendiri; aksi ulang dikirim lewat [onRetry]
/// (biasanya `context.read<XxxProvider>().retry()`).
class ErrorView extends StatelessWidget {
  const ErrorView({
    super.key,
    required this.message,
    required this.onRetry,
    this.title,
    this.icon,
  });

  /// Penjelasan dari provider, mis. "Tidak ada koneksi internet...".
  /// Ditampilkan sebagai deskripsi di bawah judul.
  final String message;
  final VoidCallback onRetry;

  /// Judul opsional; bawaan "Gagal memuat data".
  final String? title;

  /// Ikon opsional; bawaan [Icons.cloud_off_outlined].
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return StateLayout(
      icon: icon ?? Icons.cloud_off_outlined,
      // Warna "error" lembut dari tema (terang & gelap otomatis sesuai).
      iconBackground: colorScheme.errorContainer,
      iconColor: colorScheme.onErrorContainer,
      title: title ?? 'Gagal memuat data',
      description: message,
      action: FilledButton.icon(
        onPressed: onRetry,
        icon: const Icon(Icons.refresh),
        label: const Text('Coba lagi'),
        style: FilledButton.styleFrom(
          minimumSize: const Size(200, 48), // lebar & ≥48dp, mudah ditekan
        ),
      ),
    );
  }
}
