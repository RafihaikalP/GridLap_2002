import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'pages/home_page.dart';
import 'providers/circuit_provider.dart';
import 'providers/favorite_provider.dart';
import 'providers/note_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/standings_provider.dart';
import 'services/api_service.dart';
import 'services/database_service.dart';
import 'services/prefs_service.dart';
import 'theme.dart';

Future<void> main() async {
  // Wajib sebelum memakai plugin (sqflite, shared_preferences) sebelum runApp.
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase harus siap (di-await) SEBELUM runApp, karena FirebaseAuth
  // (dipakai AuthGate/halaman login) error bila Firebase belum diinisialisasi.
  // Konfigurasi proyek diambil dari firebase_options.dart (hasil flutterfire).
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Satu ApiService dipakai bersama oleh semua provider.
  final api = ApiService();

  // Pengaturan dibaca DULU sebelum runApp, supaya aplikasi langsung tampil
  // dengan tema tersimpan (tidak berkedip terang lalu gelap).
  final settings = SettingsProvider(PrefsService());
  await settings.load();

  runApp(
    MultiProvider(
      providers: [
        // `.value` dipakai karena objek SettingsProvider SUDAH dibuat di atas
        // (dan sudah di-load). `create:` dipakai bila provider yang membuat
        // objeknya sendiri. Dengan `.value`, Provider tidak membuat objek baru.
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider(create: (_) => StandingsProvider(api)),
        ChangeNotifierProvider(create: (_) => CircuitProvider(api)),
        // Favorit dibaca dari SQLite sekali saat provider pertama dibuat.
        ChangeNotifierProvider(
          create: (_) => FavoriteProvider(DatabaseService.instance)..load(),
        ),
        // Catatan dimuat per pembalap oleh NoteSection (loadNotes(driverId)).
        ChangeNotifierProvider(
          create: (_) => NoteProvider(DatabaseService.instance),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // watch → MyApp dibangun ulang saat mode gelap diganti.
    final settings = context.watch<SettingsProvider>();

    return MaterialApp(
      title: 'GridLap 2002',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: settings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: const HomePage(),
    );
  }
}
