import 'package:material_ui/material_ui.dart';

/// Keadaan "loading": indikator berputar + teks di tengah layar.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.message});

  /// Teks opsional; jika null pakai teks bawaan.
  final String? message;

  @override
  Widget build(BuildContext context) {
    final text = message ?? 'Memuat data...';
    return Semantics(
      label: text, // dibacakan oleh pembaca layar (TalkBack)
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                text,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
