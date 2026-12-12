import 'package:material_ui/material_ui.dart';

/// Keadaan "kosong": data berhasil dimuat tetapi tidak ada isinya.
class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.onRefresh,
  });

  final String message;
  final IconData icon;

  /// Opsional: jika diisi, tampilkan tombol "Muat ulang".
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Ikon hanya hiasan, teks di bawah sudah menjelaskan.
            ExcludeSemantics(
              child: Icon(icon, size: 64, color: colorScheme.outline),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (onRefresh != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh),
                label: const Text('Muat ulang'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48), // ukuran sentuh ≥48dp
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
