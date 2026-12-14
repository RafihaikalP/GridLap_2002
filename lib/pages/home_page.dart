import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/driver_standing.dart';
import '../providers/circuit_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/standings_provider.dart';
import '../widgets/circuit_card.dart';
import '../widgets/driver_card.dart';
import '../widgets/driver_list_tile.dart';
import '../widgets/empty_view.dart';
import '../widgets/error_view.dart';
import '../widgets/offline_banner.dart';
import '../widgets/podium.dart';
import '../widgets/responsive.dart';
import '../widgets/skeleton_card.dart';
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

  /// Kerangka kartu selama data pertama dimuat: grid (kolom responsif sama
  /// dengan grid asli) atau list, mengikuti pengaturan tampilan.
  /// SATU SkeletonLoading (satu AnimationController) membungkus semuanya.
  Widget _buildSkeleton(bool isGrid) {
    const itemCount = 8;
    return SkeletonLoading(
      label: 'Memuat klasemen...',
      child: isGrid
          ? LayoutBuilder(
              builder: (context, constraints) {
                final columns = gridColumnsFor(constraints.maxWidth);
                return GridView.builder(
                  // Tidak perlu digulir: hanya tampilan sementara.
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(8),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    childAspectRatio: gridAspectRatioFor(columns),
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: itemCount,
                  itemBuilder: (_, _) => const SkeletonDriverCard(),
                );
              },
            )
          : ListView.builder(
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(8),
              itemCount: itemCount,
              itemBuilder: (_, _) => const SkeletonListTile(),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // watch: tab ini dibangun ulang setiap provider memanggil notifyListeners.
    final p = context.watch<StandingsProvider>();
    // watch pengaturan: ganti grid/list di ProfilePage langsung terlihat.
    final isGrid = context.watch<SettingsProvider>().isGrid;

    // Skeleton hanya saat belum ada data. Saat tarik-untuk-refresh,
    // daftar lama tetap tampil dan spinner RefreshIndicator yang berputar.
    // Kolom pencarian tetap di tempatnya agar tata letak tidak "melompat".
    if (p.isLoading && p.isEmpty) {
      return Column(
        children: [
          _buildSearchField(),
          Expanded(child: _buildSkeleton(isGrid)),
        ],
      );
    }
    if (p.errorMessage != null) {
      return ErrorView(
        message: p.errorMessage!,
        onRetry: () => context.read<StandingsProvider>().retry(),
      );
    }
    if (p.isEmpty) {
      return EmptyView(
        title: 'Klasemen belum tersedia',
        message: 'Belum ada data klasemen. Coba muat ulang beberapa saat lagi.',
        icon: Icons.sports_motorsports_outlined,
        onRefresh: () => context.read<StandingsProvider>().retry(),
      );
    }

    // Yang tampil adalah hasil filter pencarian; p.items tetap utuh.
    final items = p.filteredItems;

    // Podium hanya saat TIDAK mencari. Saat mencari, semua hasil (termasuk
    // P1–P3) tampil di grid/list agar pencarian tetap lengkap.
    final showPodium = p.query.trim().isEmpty;
    // Top 3 dipilih dari nilai position (bukan urutan list): posisi 1, 2, 3.
    final top3 = <DriverStanding>[];
    if (showPodium) {
      for (var pos = 1; pos <= 3; pos++) {
        for (final d in p.items) {
          if (d.position == pos) {
            top3.add(d);
            break;
          }
        }
      }
    }
    // Pembalap di podium tidak diulang di grid/list → tidak ada dua Hero
    // dengan tag yang sama di satu halaman.
    final rest = items.where((d) => !top3.contains(d)).toList();

    // Data dikirim lewat constructor (W1).
    void openDetail(BuildContext context, DriverStanding standing) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => DriverDetailPage(standing: standing)),
      );
    }

    /// Satu CustomScrollView: podium + grid/list digulir sebagai SATU
    /// kesatuan, jadi tarik-untuk-refresh juga bisa dari area podium.
    Widget buildScrollView(bool grid, int columns) {
      return CustomScrollView(
        // Key: AnimatedSwitcher tahu anaknya berganti (grid ↔ list).
        key: ValueKey(
          grid ? SettingsProvider.viewGrid : SettingsProvider.viewList,
        ),
        // Selalu bisa digulir agar tarik-untuk-refresh jalan.
        physics: const AlwaysScrollableScrollPhysics(),
        // Geser daftar → keyboard pencarian tertutup.
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          if (top3.isNotEmpty)
            SliverToBoxAdapter(
              child: Podium(top3: top3, onTap: (s) => openDetail(context, s)),
            ),
          SliverPadding(
            padding: const EdgeInsets.all(8),
            sliver: grid
                ? SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns, // 2 / 3 / 4
                      childAspectRatio: gridAspectRatioFor(columns),
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    // Builder: kartu dibuat hanya saat akan terlihat (lazy).
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => DriverCard(
                        standing: rest[index],
                        onTap: () => openDetail(context, rest[index]),
                      ),
                      childCount: rest.length,
                    ),
                  )
                : SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => DriverListTile(
                        standing: rest[index],
                        onTap: () => openDetail(context, rest[index]),
                      ),
                      childCount: rest.length,
                    ),
                  ),
          ),
        ],
      );
    }

    // Gesture W6: tarik ke bawah → ambil ulang data dari API.
    // Tetap aktif saat "tidak ada yang cocok" (ListView di _buildNoMatch).
    final list = RefreshIndicator(
      onRefresh: () => context.read<StandingsProvider>().retry(),
      child: items.isEmpty
          ? _buildNoMatch(p.query)
          // Layout responsif (bonus): LayoutBuilder memberi lebar yang
          // BENAR-BENAR tersedia (constraints.maxWidth), bukan lebar layar
          // penuh seperti MediaQuery. Jadi tetap tepat di split screen.
          // Saat HP diputar, constraints berubah → builder dipanggil lagi
          // → jumlah kolom baru untuk SliverGrid.
          : LayoutBuilder(
              builder: (context, constraints) {
                final columns = gridColumnsFor(constraints.maxWidth);
                // Animasi: cross-fade 300ms saat mode grid ↔ list berganti.
                return AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (child, animation) {
                    // Widget yang sedang keluar (animasi mundur) dimatikan
                    // Hero-nya, agar tag 'driver-...' tidak dobel selama
                    // cross-fade (podium ada di kedua tampilan).
                    return AnimatedBuilder(
                      animation: animation,
                      builder: (context, c) => HeroMode(
                        enabled: animation.status != AnimationStatus.reverse,
                        child: c!,
                      ),
                      child: FadeTransition(opacity: animation, child: child),
                    );
                  },
                  child: buildScrollView(isGrid, columns),
                );
              },
            ),
    );

    // Susunan: [banner offline] → kolom pencarian → daftar (sisa layar).
    // Banner & kolom pencarian sengaja DI LUAR CustomScrollView: selalu
    // terlihat (tidak ikut tergulir) dan TextField tidak dibuang/dibangun
    // ulang saat digulir, jadi fokus & keyboard tetap aman.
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

    // Skeleton hanya saat belum ada data (lihat tab Pembalap).
    if (p.isLoading && p.isEmpty) {
      return SkeletonLoading(
        label: 'Memuat sirkuit...',
        child: ListView.builder(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(8),
          itemCount: 6,
          itemBuilder: (_, _) => const SkeletonCircuitCard(),
        ),
      );
    }
    if (p.errorMessage != null) {
      return ErrorView(
        message: p.errorMessage!,
        onRetry: () => context.read<CircuitProvider>().retry(),
      );
    }
    if (p.isEmpty) {
      return EmptyView(
        title: 'Sirkuit belum tersedia',
        message: 'Belum ada data sirkuit. Coba muat ulang beberapa saat lagi.',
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
