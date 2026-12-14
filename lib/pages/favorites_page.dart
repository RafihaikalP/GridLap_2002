import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/favorite.dart';
import '../providers/circuit_provider.dart';
import '../providers/favorite_provider.dart';
import '../providers/standings_provider.dart';
import '../widgets/empty_view.dart';
import '../widgets/loading_view.dart';
import 'circuit_detail_page.dart';
import 'driver_detail_page.dart';

/// Halaman daftar favorit (data dari SQLite lewat FavoriteProvider).
/// Geser item ke kiri untuk menghapus (gesture Dismissible, W6).
class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  /// Buka halaman detail sesuai jenis favorit. Data detail diambil dari
  /// provider API yang sudah dimuat di Home (dicari berdasarkan id).
  void _openDetail(BuildContext context, Favorite f) {
    if (f.type == Favorite.typeDriver) {
      final items = context.read<StandingsProvider>().items;
      final matches = items.where((s) => s.driverId == f.refId);
      if (matches.isEmpty) {
        _showMessage(context, 'Data pembalap belum dimuat');
        return;
      }
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DriverDetailPage(standing: matches.first),
        ),
      );
    } else if (f.type == Favorite.typeCircuit) {
      final items = context.read<CircuitProvider>().items;
      final matches = items.where((c) => c.circuitId == f.refId);
      if (matches.isEmpty) {
        _showMessage(context, 'Data sirkuit belum dimuat');
        return;
      }
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CircuitDetailPage(circuit: matches.first),
        ),
      );
    }
  }

  void _showMessage(BuildContext context, String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    // watch: halaman dibangun ulang saat favorit ditambah/dihapus.
    final fav = context.watch<FavoriteProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Favorit')),
      body: _buildBody(context, fav),
    );
  }

  Widget _buildBody(BuildContext context, FavoriteProvider fav) {
    if (fav.isLoading) {
      return const LoadingView(message: 'Memuat favorit...');
    }
    if (fav.favorites.isEmpty) {
      return const EmptyView(
        title: 'Belum ada favorit',
        message: 'Tekan ikon hati pada pembalap atau sirkuit untuk menyimpannya di sini.',
        icon: Icons.favorite_border,
      );
    }

    final items = fav.favorites;
    return Column(
      children: [
        // Petunjuk gesture untuk pengguna.
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              const Icon(Icons.swipe_left, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Geser ke kiri untuk menghapus',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, index) {
              final f = items[index];
              final isDriver = f.type == Favorite.typeDriver;

              return Dismissible(
                // Key unik per item agar Flutter tahu item mana yang digeser.
                key: ValueKey('${f.type}-${f.refId}'),
                direction: DismissDirection.endToStart, // hanya geser ke kiri
                background: Container(
                  color: Theme.of(context).colorScheme.error,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Icon(
                    Icons.delete,
                    color: Theme.of(context).colorScheme.onError,
                  ),
                ),
                onDismissed: (_) {
                  // remove() menghapus dari memori dulu (sinkron), lalu DB.
                  context.read<FavoriteProvider>().remove(f);
                  _showMessage(context, 'Dihapus');
                },
                child: Semantics(
                  hint: 'Geser ke kiri untuk menghapus',
                  child: ListTile(
                    leading: Icon(
                      isDriver ? Icons.sports_motorsports : Icons.flag,
                    ),
                    title: Text(f.title),
                    subtitle: f.subtitle == null ? null : Text(f.subtitle!),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _openDetail(context, f),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
