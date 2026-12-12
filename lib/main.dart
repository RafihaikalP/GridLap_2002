import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'pages/home_page.dart';
import 'providers/circuit_provider.dart';
import 'providers/favorite_provider.dart';
import 'providers/note_provider.dart';
import 'providers/standings_provider.dart';
import 'services/api_service.dart';
import 'services/database_service.dart';
import 'theme.dart';

void main() {
  // Wajib sebelum memakai plugin (sqflite) sebelum/di sekitar runApp.
  WidgetsFlutterBinding.ensureInitialized();

  // Satu ApiService dipakai bersama oleh semua provider.
  final api = ApiService();

  runApp(
    MultiProvider(
      providers: [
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
    return MaterialApp(
      title: 'GridLap 2002',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: const HomePage(),
    );
  }
}
