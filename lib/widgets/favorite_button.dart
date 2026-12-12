import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/favorite_provider.dart';

/// Tombol hati untuk menyimpan/menghapus favorit.
/// Dipakai ulang di DriverCard (Home) dan DriverDetailPage.
class FavoriteButton extends StatelessWidget {
  const FavoriteButton({
    super.key,
    required this.type,
    required this.refId,
    required this.title,
    this.subtitle,
  });

  final String type; // Favorite.typeDriver / Favorite.typeCircuit
  final String refId;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    // watch: tombol dibangun ulang saat daftar favorit berubah.
    final isFav = context.watch<FavoriteProvider>().isFavorite(type, refId);
    final colorScheme = Theme.of(context).colorScheme;

    return IconButton(
      // IconButton bawaan sudah berukuran sentuh 48x48 dp.
      tooltip: isFav ? 'Hapus dari favorit' : 'Tambah ke favorit',
      onPressed: () {
        // read: hanya memanggil aksi, tidak perlu rebuild.
        context.read<FavoriteProvider>().toggle(
          type: type,
          refId: refId,
          title: title,
          subtitle: subtitle,
        );
      },
      // Animasi implisit: ikon lama mengecil, ikon baru membesar.
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        transitionBuilder: (child, animation) =>
            ScaleTransition(scale: animation, child: child),
        child: Icon(
          isFav ? Icons.favorite : Icons.favorite_border,
          // Key berbeda agar AnimatedSwitcher tahu ikonnya berganti.
          key: ValueKey(isFav),
          color: isFav ? colorScheme.error : null,
        ),
      ),
    );
  }
}
