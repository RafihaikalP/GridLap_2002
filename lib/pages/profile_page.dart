import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';

/// Halaman profil & pengaturan tampilan (mode gelap, grid/list).
/// Pengaturan disimpan lewat SettingsProvider → shared_preferences (W5).
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    // watch: halaman dibangun ulang saat pengaturan berubah.
    final settings = context.watch<SettingsProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Profil & Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          // --- Bagian akun ---
          // Sementara (placeholder). Di W7 diganti email dari Firebase Auth
          // + tombol Logout (AuthService.signOut).
          ListTile(
            leading: CircleAvatar(
              radius: 24,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Icon(
                Icons.person,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            title: const Text('Tamu'),
            subtitle: const Text('Login belum aktif'),
          ),
          const Divider(),

          // --- Bagian tampilan ---
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Semantics(
              header: true,
              child: Text(
                'Tampilan',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode),
            title: const Text('Mode gelap'),
            value: settings.isDarkMode,
            // read: hanya memanggil aksi, provider yang notifyListeners.
            onChanged: (v) => context.read<SettingsProvider>().setDarkMode(v),
          ),
          const ListTile(
            leading: Icon(Icons.dashboard_customize_outlined),
            title: Text('Mode tampilan'),
            subtitle: Text('Berlaku untuk daftar pembalap'),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: SettingsProvider.viewGrid,
                  icon: Icon(Icons.grid_view),
                  label: Text('Grid'),
                  tooltip: 'Tampilkan pembalap sebagai grid',
                ),
                ButtonSegment(
                  value: SettingsProvider.viewList,
                  icon: Icon(Icons.view_list),
                  label: Text('List'),
                  tooltip: 'Tampilkan pembalap sebagai daftar',
                ),
              ],
              selected: {settings.viewMode},
              onSelectionChanged: (selection) => context
                  .read<SettingsProvider>()
                  .setViewMode(selection.first),
              style: SegmentedButton.styleFrom(
                minimumSize: const Size(48, 48), // ukuran sentuh ≥48dp
              ),
            ),
          ),
        ],
      ),
    );
  }
}
