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
import '../widgets/responsive.dart';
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
  // Isi kolom pencarian. Debounce TIDAK di sini, tetapi di provider.
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    // Kembalikan teks pencarian terakhir yang disimpan provider.
    _searchController = TextEditingController(
      text: context.read<StandingsProvider>().query,
    );
    // Ambil data sekali setelah frame pertama (bukan di build()).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StandingsProvider>().load();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Tombol ✕ dan "Hapus pencarian": kosongkan field + filter langsung.
  void _clearSearch() {
    _searchController.clear();
    context.read<StandingsProvider>().clearQuery();
  }

  /// Kolom pencarian di atas grid/list.
  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Semantics(
        label: 'Kolom pencarian pembalap',
        textField: true,
        child: TextField(
          controller: _searchController,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: 'Cari nama, tim, atau kebangsaan',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
            // Tombol hapus hanya muncul bila field berisi teks.
            suffixIcon: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _searchController,
              builder: (context, value, _) => value.text.isEmpty
                  ? const SizedBox.shrink()
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      tooltip: 'Hapus pencarian',
                      onPressed: _clearSearch,
                    ),
            ),
          ),
          // Setiap ketikan dikirim ke provider; provider yang menunggu 400 ms.
          onChanged: (v) => context.read<StandingsProvider>().setQuery(v),
        ),
      ),
    );
  }

  /// Keadaan "tidak ada yang cocok". Tetap bisa ditarik untuk refresh.
  Widget _buildNoMatch(String query) {
    return LayoutBuilder(
      builder: (context, constraints) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ExcludeSemantics(
                      child: Icon(
                        Icons.search_off,
                        size: 64,
                        color: Theme.of(context).colorScheme.outline,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Tidak ada pembalap yang cocok dengan "$query"',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _clearSearch,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48), // ≥48dp
                      ),
                      child: const Text('Hapus pencarian'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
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

    // Yang tampil adalah hasil filter pencarian; p.items tetap utuh.
    final items = p.filteredItems;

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
    // Tetap aktif saat "tidak ada yang cocok" (ListView di _buildNoMatch).
    final list = RefreshIndicator(
      onRefresh: () => context.read<StandingsProvider>().retry(),
      child: items.isEmpty
          ? _buildNoMatch(p.query)
          // Animasi: cross-fade 300ms saat mode grid ↔ list berganti.
          : AnimatedSwitcher(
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
                  // Layout responsif (bonus): LayoutBuilder memberi lebar yang
                  // BENAR-BENAR tersedia untuk grid (constraints.maxWidth),
                  // bukan lebar layar penuh seperti MediaQuery. Jadi tetap
                  // tepat di split screen. Saat HP diputar, constraints
                  // berubah → builder dipanggil lagi → jumlah kolom baru.
                  // Key dipasang di LayoutBuilder karena dialah anak langsung
                  // AnimatedSwitcher.
                  ? LayoutBuilder(
                      key: const ValueKey(SettingsProvider.viewGrid),
                      builder: (context, constraints) {
                        final columns = gridColumnsFor(constraints.maxWidth);
                        return GridView.builder(
                          // Selalu bisa digulir agar tarik-untuk-refresh jalan.
                          physics: const AlwaysScrollableScrollPhysics(),
                          // Geser daftar → keyboard pencarian tertutup.
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.all(8),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: columns, // 2 / 3 / 4
                                childAspectRatio: gridAspectRatioFor(columns),
                                crossAxisSpacing: 8,
                                mainAxisSpacing: 8,
                              ),
                          itemCount: items.length,
                          itemBuilder: (context, index) => DriverCard(
                            standing: items[index],
                            onTap: () => openDetail(context, index),
                          ),
                        );
                      },
                    )
                  : ListView.builder(
                      key: const ValueKey(SettingsProvider.viewList),
                      physics: const AlwaysScrollableScrollPhysics(),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.all(8),
                      itemCount: items.length,
                      itemBuilder: (context, index) => DriverListTile(
                        standing: items[index],
                        onTap: () => openDetail(context, index),
                      ),
                    ),
            ),
    );

    // Susunan: [banner offline] → kolom pencarian → daftar (sisa layar).
    // Banner muncul bila API gagal tapi ada data cache SQLite (bonus).
    return Column(
      children: [
        if (p.isOffline)
          OfflineBanner(
            message: p.offlineReason ?? 'Gagal mengambil data terbaru.',
            cachedAt: p.cachedAt,
            onRetry: () => context.read<StandingsProvider>().retry(),
          ),
        _buildSearchField(),
        Expanded(child: list),
      ],
    );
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
