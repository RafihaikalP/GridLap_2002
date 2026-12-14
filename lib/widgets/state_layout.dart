import 'package:material_ui/material_ui.dart';

/// Tata letak bersama untuk EmptyView & ErrorView:
/// ikon besar dalam lingkaran lembut → judul → deskripsi → tombol.
///
/// Aman di layar pendek (HP mendatar): isi dibungkus SingleChildScrollView,
/// jadi bila tidak muat bisa digulir, bukan overflow (garis kuning-hitam).
/// Bila muat, isi tetap di tengah layar berkat minHeight dari LayoutBuilder.
class StateLayout extends StatelessWidget {
  const StateLayout({
    super.key,
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.title,
    required this.description,
    this.action,
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String title;
  final String description;

  /// Tombol opsional (mis. "Coba lagi" atau "Muat ulang").
  final Widget? action;

  static const double _padding = 24;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final content = ConstrainedBox(
      // Teks tidak terlalu lebar di tablet → tetap enak dibaca.
      constraints: const BoxConstraints(maxWidth: 320),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Ikon hanya hiasan; judul & deskripsi sudah menjelaskan.
          ExcludeSemantics(
            child: Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                color: iconBackground,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 56, color: iconColor),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          if (action != null) ...[const SizedBox(height: 24), action!],
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        // Tinggi minimum = tinggi area dikurangi padding atas-bawah, agar
        // Center bisa menaruh isi di tengah. Jika tinggi tak terbatas
        // (jarang), cukup 0.
        final minHeight = constraints.hasBoundedHeight
            ? (constraints.maxHeight - _padding * 2).clamp(0.0, double.infinity)
            : 0.0;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(_padding),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: Center(child: content),
          ),
        );
      },
    );
  }
}
