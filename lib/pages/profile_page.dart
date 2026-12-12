import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';
import '../services/auth_service.dart';

/// Halaman profil & pengaturan tampilan (mode gelap, grid/list) + logout.
/// Pengaturan disimpan lewat SettingsProvider → shared_preferences (W5).
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  /// Tombol Keluar → konfirmasi → logout → kembali ke route paling bawah.
  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Kamu perlu login lagi untuk membuka aplikasi.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    await context.read<AuthService>().logout();
    if (!context.mounted) return;

    // ProfilePage dibuka dengan Navigator.push, jadi ia berada DI ATAS
    // AuthGate. Setelah logout, AuthGate (route pertama) sudah berganti ke
    // LoginPage, tetapi masih tertutup halaman ini. popUntil(isFirst)
    // menutup semua route di atasnya sehingga LoginPage terlihat.
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    // watch: halaman dibangun ulang saat pengaturan berubah.
    final settings = context.watch<SettingsProvider>();
    final theme = Theme.of(context);
    // read: email hanya dibaca sekali; halaman ini hanya bisa dibuka saat login.
    final email = context.read<AuthService>().currentUser?.email ?? '-';

    return Scaffold(
      appBar: AppBar(title: const Text('Profil & Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          // --- Bagian akun (email dari Firebase Auth) ---
          ListTile(
            leading: CircleAvatar(
              radius: 24,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Icon(
                Icons.person,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            title: Text(email),
            subtitle: const Text('Masuk dengan email'),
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
          const Divider(),

          // --- Logout ---
          Padding(
            padding: const EdgeInsets.all(16),
            child: OutlinedButton.icon(
              icon: const Icon(Icons.logout),
              label: const Text('Keluar'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                foregroundColor: theme.colorScheme.error,
              ),
              onPressed: () => _confirmLogout(context),
            ),
          ),
        ],
      ),
    );
  }
}
