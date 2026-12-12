import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/circuit_provider.dart';
import '../providers/standings_provider.dart';
import '../widgets/circuit_card.dart';
import '../widgets/driver_card.dart';
import '../widgets/empty_view.dart';
import '../widgets/error_view.dart';
import '../widgets/loading_view.dart';
import 'circuit_detail_page.dart';
import 'driver_detail_page.dart';
import 'favorites_page.dart';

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

    if (p.isLoading) {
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
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.7, // lebih tinggi daripada lebar agar teks muat
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final s = items[index];
        return DriverCard(
          standing: s,
          // Data dikirim lewat constructor (W1).
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => DriverDetailPage(standing: s)),
          ),
        );
      },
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

    if (p.isLoading) {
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
    return ListView.builder(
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
    );
  }
}
