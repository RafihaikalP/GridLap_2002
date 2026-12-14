import 'package:material_ui/material_ui.dart';

/// Satu baris info di halaman detail: ikon + label + nilai.
/// Dipakai ulang oleh DriverDetailPage dan CircuitDetailPage.
class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String value;

  /// Widget kecil opsional di kanan (mis. TeamDot warna tim).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      // Dibaca pembaca layar sebagai satu kalimat, mis. "Poin: 427".
      label: '$label: $value',
      excludeSemantics: true,
      child: ListTile(
        leading: Icon(icon),
        // Label kecil di atas, nilai tebal di bawah: nilai panjang
        // (mis. nama sirkuit) membungkus ke baris baru, tidak overflow.
        title: Text(label, style: Theme.of(context).textTheme.bodySmall),
        subtitle: Text(
          value,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        trailing: trailing,
      ),
    );
  }
}
