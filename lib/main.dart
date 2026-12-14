import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'pages/auth_gate.dart';
import 'providers/circuit_provider.dart';
import 'providers/favorite_provider.dart';
import 'providers/note_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/standings_provider.dart';
import 'services/api_service.dart';
import 'services/auth_service.dart';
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

  // Satu AuthService untuk seluruh aplikasi (login, logout, status login).
  final auth = AuthService();

  // Pengaturan dibaca DULU sebelum runApp, supaya aplikasi langsung tampil
  // dengan tema tersimpan (tidak berkedip terang lalu gelap).
  // Satu PrefsService dipakai bersama oleh pengaturan dan pencarian.
  final prefs = PrefsService();
  final settings = SettingsProvider(prefs);
  await settings.load();

  // Klasemen dibuat di sini (bukan dengan `create:`) agar teks pencarian
  // terakhir sudah dibaca SEBELUM runApp → kolom pencarian langsung terisi.
  // DatabaseService untuk cache offline klasemen (tabel api_cache).
  final standings = StandingsProvider(
    api,
    DatabaseService.instance,
    prefs: prefs,
  );
  await standings.restoreLastSearch();

  // Favorit & catatan dibuat di sini (bukan di bawah AuthGate) karena
  // FavoritesPage, DriverDetailPage, dan ProfilePage dibuka dengan
  // Navigator.push — route baru berada di bawah MaterialApp, jadi provider
  // harus berada DI ATAS MaterialApp agar bisa ditemukan.
  final favorites = FavoriteProvider(DatabaseService.instance);
  final notes = NoteProvider(DatabaseService.instance);

  // Ikuti status login: setiap kali pengguna berganti, uid provider diganti.
  // - login  → user baru → favorit milik uid itu dimuat dari SQLite.
  // - logout → null → daftar di memori dikosongkan.
  // Jadi akun lain di HP yang sama tidak pernah melihat favorit akun lain.
  auth.authStateChanges().listen((user) {
    favorites.setUser(user?.uid);
    notes.setUser(user?.uid);
  });

  runApp(
    MultiProvider(
      providers: [
        // Provider biasa (bukan ChangeNotifier): AuthService tidak punya
        // state untuk di-watch; status login didengar lewat Stream.
        Provider<AuthService>.value(value: auth),
        // `.value` dipakai karena objek SettingsProvider SUDAH dibuat di atas
        // (dan sudah di-load). `create:` dipakai bila provider yang membuat
        // objeknya sendiri. Dengan `.value`, Provider tidak membuat objek baru.
        ChangeNotifierProvider.value(value: settings),
        // Klasemen + pencarian (sudah dibuat & di-restore di atas).
        ChangeNotifierProvider.value(value: standings),
        ChangeNotifierProvider(create: (_) => CircuitProvider(api)),
        // Favorit dimuat oleh setUser(uid) saat ada pengguna login.
        ChangeNotifierProvider.value(value: favorites),
        // Catatan dimuat per pembalap oleh NoteSection (loadNotes(driverId)).
        ChangeNotifierProvider.value(value: notes),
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
      // Sembunyikan pita "DEBUG" di pojok kanan atas saat mode debug.
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: settings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      // AuthGate memilih LoginPage atau HomePage sesuai status login.
      home: const AuthGate(),
    );
  }
}
