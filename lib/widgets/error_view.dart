import 'package:material_ui/material_ui.dart';

/// Keadaan "error": pesan kesalahan + tombol "Coba lagi".
/// Widget ini tidak memanggil API sendiri; aksi ulang dikirim lewat [onRetry]
/// (biasanya `context.read<XxxProvider>().retry()`).
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Icon(
                Icons.error_outline,
                size: 64,
                color: colorScheme.error, // warna error dari tema
              ),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(48, 48), // ukuran sentuh ≥48dp
              ),
            ),
          ],
        ),
      ),
    );
  }
}
