import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/circuit_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/standings_provider.dart';
import '../widgets/circuit_card.dart';
import '../widgets/driver_card.dart';
import '../widgets/driver_list_tile.dart';
import '../widgets/empty_view.dart';
import '../widgets/error_view.dart';
import '../widgets/loading_view.dart';
import '../widgets/offline_banner.dart';
import 'circuit_detail_page.dart';
import 'driver_detail_page.dart';
import 'favorites_page.dart';
import 'profile_page.dart';

/// Halaman utama: dua tab, "Pembalap" (grid klasemen) dan "Sirkuit" (list).
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('GridLap 2002'),
          actions: [
            // Buka halaman daftar favorit.
            IconButton(
              icon: const Icon(Icons.favorite),
              tooltip: 'Favorit',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const FavoritesPage()),
              ),
            ),
            // Buka halaman profil & pengaturan.
            IconButton(
              icon: const Icon(Icons.account_circle),
              tooltip: 'Profil',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfilePage()),
              ),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.sports_motorsports), text: 'Pembalap'),
              Tab(icon: Icon(Icons.flag), text: 'Sirkuit'),
            ],
          ),
        ),
        body: const TabBarView(children: [_DriversTab(), _CircuitsTab()]),
      ),
    );
  }
}

/// Tab klasemen pembalap.
class _DriversTab extends StatefulWidget {
  const _DriversTab();

  @override
  State<_DriversTab> createState() => _DriversTabState();
}

class _DriversTabState extends State<_DriversTab> {
  @override
  void initState() {
    super.initState();
    // Ambil data sekali setelah frame pertama (bukan di build()).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StandingsProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    // watch: tab ini dibangun ulang setiap provider memanggil notifyListeners.
    final p = context.watch<StandingsProvider>();
    // watch pengaturan: ganti grid/list di ProfilePage langsung terlihat.
    final isGrid = context.watch<SettingsProvider>().isGrid;

    // LoadingView hanya saat belum ada data. Saat tarik-untuk-refresh,
    // daftar lama tetap tampil dan spinner RefreshIndicator yang berputar.
    if (p.isLoading && p.isEmpty) {
      return const LoadingView(message: 'Memuat klasemen...');
    }
    if (p.errorMessage != null) {
      return ErrorView(
        message: p.errorMessage!,
        onRetry: () => context.read<StandingsProvider>().retry(),
      );
    }
    if (p.isEmpty) {
      return EmptyView(
        message: 'Belum ada data klasemen.',
        icon: Icons.sports_motorsports_outlined,
        onRefresh: () => context.read<StandingsProvider>().retry(),
      );
    }

    final items = p.items;

    // Data dikirim lewat constructor (W1).
    void openDetail(BuildContext context, int index) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DriverDetailPage(standing: items[index]),
        ),
      );
    }

    // Gesture W6: tarik ke bawah → ambil ulang data dari API.
    final list = RefreshIndicator(
      onRefresh: () => context.read<StandingsProvider>().retry(),
      // Animasi: cross-fade 300ms saat mode grid ↔ list berganti.
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        transitionBuilder: (child, animation) {
          // Widget yang sedang keluar (animasi mundur) dimatikan Hero-nya,
          // agar tag 'driver-...' tidak dobel selama cross-fade.
          return AnimatedBuilder(
            animation: animation,
            builder: (context, c) => HeroMode(
              enabled: animation.status != AnimationStatus.reverse,
              child: c!,
            ),
            child: FadeTransition(opacity: animation, child: child),
          );
        },
        child: isGrid
            ? GridView.builder(
                key: const ValueKey(SettingsProvider.viewGrid),
                // Selalu bisa digulir agar tarik-untuk-refresh tetap jalan.
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(8),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.7, // lebih tinggi daripada lebar
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: items.length,
                itemBuilder: (context, index) => DriverCard(
                  standing: items[index],
                  onTap: () => openDetail(context, index),
                ),
              )
            : ListView.builder(
                key: const ValueKey(SettingsProvider.viewList),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(8),
                itemCount: items.length,
                itemBuilder: (context, index) => DriverListTile(
                  standing: items[index],
                  onTap: () => openDetail(context, index),
                ),
              ),
      ),
    );

    // Bonus cache offline: API gagal tapi ada data tersimpan di SQLite →
    // banner di atas daftar. Expanded agar daftar mengisi sisa layar.
    if (p.isOffline) {
      return Column(
        children: [
          OfflineBanner(
            message: p.offlineReason ?? 'Gagal mengambil data terbaru.',
            cachedAt: p.cachedAt,
            onRetry: () => context.read<StandingsProvider>().retry(),
          ),
          Expanded(child: list),
        ],
      );
    }
    return list;
  }
}

/// Tab daftar sirkuit.
class _CircuitsTab extends StatefulWidget {
  const _CircuitsTab();

  @override
  State<_CircuitsTab> createState() => _CircuitsTabState();
}

class _CircuitsTabState extends State<_CircuitsTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CircuitProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<CircuitProvider>();

    // LoadingView hanya saat belum ada data (lihat tab Pembalap).
    if (p.isLoading && p.isEmpty) {
      return const LoadingView(message: 'Memuat sirkuit...');
    }
    if (p.errorMessage != null) {
      return ErrorView(
        message: p.errorMessage!,
        onRetry: () => context.read<CircuitProvider>().retry(),
      );
    }
    if (p.isEmpty) {
      return EmptyView(
        message: 'Belum ada data sirkuit.',
        icon: Icons.flag_outlined,
        onRefresh: () => context.read<CircuitProvider>().retry(),
      );
    }

    final items = p.items;
    // Gesture W6: tarik ke bawah → ambil ulang data dari API.
    return RefreshIndicator(
      onRefresh: () => context.read<CircuitProvider>().retry(),
      child: ListView.builder(
        // Selalu bisa digulir agar tarik-untuk-refresh tetap jalan.
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(8),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final c = items[index];
          return CircuitCard(
            circuit: c,
            // Data dikirim lewat constructor (W1).
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => CircuitDetailPage(circuit: c)),
            ),
          );
        },
      ),
    );
  }
}
