import 'package:material_ui/material_ui.dart';

/// Strip di atas daftar saat data yang tampil berasal dari cache SQLite
/// (API gagal). Tombol "Coba lagi" memanggil [onRetry]
/// (biasanya `context.read<StandingsProvider>().retry()`).
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({
    super.key,
    required this.message,
    required this.onRetry,
    this.cachedAt,
  });

  /// Alasan gagal dari API (mis. "Tidak ada koneksi internet...").
  final String message;
  final VoidCallback onRetry;

  /// Kapan data cache disimpan; null → tanggal tidak ditampilkan.
  final DateTime? cachedAt;

  /// DateTime → "dd/MM/yyyy HH:mm" tanpa paket tambahan.
  static String formatDate(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final when = cachedAt;
    final subtitle = when == null
        ? 'Menampilkan data tersimpan'
        : 'Menampilkan data tersimpan (${formatDate(when.toLocal())})';

    return Material(
      color: colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Icon(Icons.cloud_off, color: colorScheme.onErrorContainer),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Mode offline',
                    style: textTheme.titleSmall?.copyWith(
                      color: colorScheme.onErrorContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onErrorContainer,
                    ),
                  ),
                  Text(
                    message,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onErrorContainer,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonal(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                minimumSize: const Size(48, 48), // ukuran sentuh ≥48dp
              ),
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
