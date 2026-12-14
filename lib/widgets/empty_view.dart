import 'package:material_ui/material_ui.dart';

import 'state_layout.dart';

/// Keadaan "kosong": data berhasil dimuat tetapi tidak ada isinya.
/// Tampilan: ikon besar dalam lingkaran, judul, [message] sebagai
/// deskripsi, dan tombol "Muat ulang" bila [onRefresh] diisi.
class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.onRefresh,
    this.title,
  });

  /// Penjelasan singkat, ditampilkan sebagai deskripsi di bawah judul.
  final String message;
  final IconData icon;

  /// Opsional: jika diisi, tampilkan tombol "Muat ulang".
  final VoidCallback? onRefresh;

  /// Judul opsional; bawaan "Belum ada data".
  final String? title;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return StateLayout(
      icon: icon,
      // Netral (bukan merah): kosong bukan kesalahan.
      iconBackground: colorScheme.surfaceContainerHighest,
      iconColor: colorScheme.primary,
      title: title ?? 'Belum ada data',
      description: message,
      action: onRefresh == null
          ? null
          : FilledButton.tonalIcon(
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh),
              label: const Text('Muat ulang'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(200, 48), // ukuran sentuh ≥48dp
              ),
            ),
    );
  }
}
